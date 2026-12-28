#!/usr/bin/env python3
"""Rewrites a storyboard compiled by today's ibtool into the format Xcode used in the iOS 5 and 6 days.

    convert_storyboard.py Source.storyboard New.storyboardc Old.storyboardc

What changes in each nib:
  - the archive says coder version 9 instead of 10
  - frames are 32-bit floats instead of doubles
  - keys that came after iOS 6 are dropped
  - frames come from the storyboard, because today's ibtool lays everything out for a modern iPhone

Used by build_ipa.sh.
"""
import os
import plistlib
import struct
import sys
import xml.etree.ElementTree as ElementTree

NEWER_KEYS = set('''
    IBUINibLNEVersionKey NSColorSpace NSRGB UIActivityIndicatorViewStyle-Modern UIAttributedTitle UIBarPosition
    UIBarTranslucence UICenterItemGroups UIDeepDrawRect UIEnablesReturnKeyAutomatically UIEstimatedRowHeight
    UIEstimatedSectionFooterHeight UIEstimatedSectionHeaderHeight UIFillerRowHeight UIInsetsContentViewsToSafeArea
    UILargeTitleDisplayMode UINibTraitStorageListsKey UIPrefetchingEnabled UIResourceCatalogName UIRightBarButtonItems
    UIScrollViewContentInsetAdjustmentBehavior UIScrollViewIndicatorInsetAdjustmentBehavior UISearchBarTranslucence
    UISectionHeaderTopPadding UISecureTextEntry UISeparatorInsetReference UISymbolImageConfiguration
    UISystemSymbolResourceName UIViewContentHuggingPriority UIViewLargeContentStoredProperties UIViewLayoutMargins
    UIViewLayoutMarginsAreDirectional UIViewSemanticContentAttribute
'''.split())

# Bars that belong to a tab bar or navigation controller, which places them itself.
CONTROLLER_BARS = {'UINavigationBar': (0, 0, 320, 44), 'UITabBar': (0, 431, 320, 49)}

DATA, NIL, REFERENCE, DOUBLE = 8, 9, 10, 7
NUMBERS = {0: 'b', 1: '<h', 2: '<i', 3: '<q', 6: '<f', 7: '<d'}


def read_varint(data, at):
    result = shift = 0
    while True:
        byte = data[at]
        at += 1
        result |= (byte & 0x7F) << shift
        shift += 7
        if byte & 0x80:
            return result, at


def write_varint(number):
    result = bytearray()
    while number > 0x7F:
        result.append(number & 0x7F)
        number >>= 7
    result.append(number | 0x80)
    return bytes(result)


def read_nib(path):
    """Returns a list of (class name, [[key, type, value], ...])."""
    with open(path, 'rb') as file:
        data = file.read()
    if data[:10] != b'NIBArchive':
        sys.exit(f'{path}: not a NIBArchive')
    (_, _, object_count, objects_at, key_count, keys_at,
     value_count, values_at, class_count, classes_at) = struct.unpack('<10I', data[10:50])

    keys, at = [], keys_at
    for _ in range(key_count):
        size, at = read_varint(data, at)
        keys.append(data[at:at + size].decode())
        at += size

    classes, at = [], classes_at
    for _ in range(class_count):
        size, at = read_varint(data, at)
        fallbacks, at = read_varint(data, at)
        at += 4 * fallbacks
        classes.append(data[at:at + size].rstrip(b'\0').decode())
        at += size

    values, at = [], values_at
    for _ in range(value_count):
        key, at = read_varint(data, at)
        kind = data[at]
        at += 1
        value = None
        if kind in NUMBERS:
            size = struct.calcsize(NUMBERS[kind])
            value = struct.unpack(NUMBERS[kind], data[at:at + size])[0]
            at += size
        elif kind == DATA:
            size, at = read_varint(data, at)
            value = data[at:at + size]
            at += size
        elif kind == REFERENCE:
            value = struct.unpack('<I', data[at:at + 4])[0]
            at += 4
        elif kind not in (4, 5, NIL):       # 4 is false, 5 is true
            sys.exit(f'{path}: unknown value type {kind}')
        values.append([keys[key], kind, value])

    objects, at = [], objects_at
    for _ in range(object_count):
        name, at = read_varint(data, at)
        first, at = read_varint(data, at)
        count, at = read_varint(data, at)
        objects.append((classes[name], values[first:first + count]))
    return objects


def write_nib(objects, path):
    keys, classes = {}, {}
    object_data, value_data, value_count = b'', b'', 0
    for name, values in objects:
        object_data += write_varint(classes.setdefault(name, len(classes)))
        object_data += write_varint(value_count) + write_varint(len(values))
        value_count += len(values)
        for key, kind, value in values:
            value_data += write_varint(keys.setdefault(key, len(keys))) + bytes([kind])
            if kind in NUMBERS:
                value_data += struct.pack(NUMBERS[kind], value)
            elif kind == DATA:
                value_data += write_varint(len(value)) + value
            elif kind == REFERENCE:
                value_data += struct.pack('<I', value)
    key_data = b''.join(write_varint(len(key.encode())) + key.encode() for key in keys)
    class_data = b''.join(write_varint(len(name) + 1) + write_varint(0) + name.encode() + b'\0' for name in classes)

    objects_at = 50
    keys_at = objects_at + len(object_data)
    values_at = keys_at + len(key_data)
    classes_at = values_at + len(value_data)
    with open(path, 'wb') as file:
        file.write(b'NIBArchive' + struct.pack('<10I', 1, 9, len(objects), objects_at, len(keys), keys_at,
                                               value_count, values_at, len(classes), classes_at))
        file.write(object_data + key_data + value_data + class_data)


def value_of(objects, index, key):
    return next((value for name, _, value in objects[index][1] if name == key), None)


def find_frames(objects, index, element, frames):
    """Walks a view in the nib and its element in the storyboard side by side."""
    rect = element.find("rect[@key='frame']")
    if rect is None:
        sys.exit(f"The view {element.get('id')} has no frame in the storyboard")
    frames[index] = tuple(float(rect.get(side)) for side in ('x', 'y', 'width', 'height'))

    header, header_element = value_of(objects, index, 'UITableHeaderView'), element.find("*[@key='tableHeaderView']")
    if header is not None and header_element is not None:
        find_frames(objects, header, header_element, frames)

    list_index = value_of(objects, index, 'UISubviews')
    children = [value for key, _, value in objects[list_index][1] if key == 'UINibEncoderEmptyKey'] if list_index else []
    children = [child for child in children if child not in frames]
    elements = element.findall('subviews/*')
    if len(children) != len(elements):
        sys.exit(f"The view {element.get('id')} has {len(elements)} subviews in the storyboard and {len(children)} in the nib")
    for child, child_element in zip(children, elements):
        find_frames(objects, child, child_element, frames)


def convert(source, destination, views):
    objects = read_nib(source)
    name = os.path.basename(source)[:-len('.nib')]
    frames = {}
    if '-view-' in name:
        view_id = name.split('-view-')[1]
        # The only view that nobody contains is the main one.
        contained = {value for kind, values in objects if kind == 'NSMutableArray' for _, _, value in values}
        contained |= {value_of(objects, index, 'UITableHeaderView') for index in range(len(objects))}
        mains = [index for index in range(len(objects))
                 if value_of(objects, index, 'UIBounds') is not None and index not in contained]
        if len(mains) != 1:
            sys.exit(f'{name}: expected one main view, found {len(mains)}')
        find_frames(objects, mains[0], views[view_id], frames)
    else:
        for index, (kind, _) in enumerate(objects):
            if kind in CONTROLLER_BARS:
                frames[index] = CONTROLLER_BARS[kind]

    converted = []
    for index, (kind, values) in enumerate(objects):
        kept = []
        for key, value_type, value in values:
            if key in NEWER_KEYS or value_type == NIL:
                continue
            if key == 'UIText' and value_of(objects, value, 'NS.bytes') == b'':
                continue
            if key in ('UIBounds', 'UICenter'):
                if index not in frames:
                    sys.exit(f'{name}: no frame for a {kind}')
                x, y, width, height = frames[index]
                numbers = (0, 0, width, height) if key == 'UIBounds' else (x + width / 2, y + height / 2)
                value = b'\x06' + struct.pack(f'<{len(numbers)}f', *numbers)
            elif value_type == DOUBLE or (value_type == DATA and key != 'NS.bytes'):
                sys.exit(f"{name}: don't know how to convert {key} of a {kind}")
            kept.append((key, value_type, value))
        converted.append((kind, kept))

    # Leave out what only the dropped keys pointed to.
    reachable, waiting = set(), [0]
    while waiting:
        index = waiting.pop()
        if index not in reachable:
            reachable.add(index)
            waiting += [value for _, value_type, value in converted[index][1] if value_type == REFERENCE]
    order = {old: new for new, old in enumerate(sorted(reachable))}
    write_nib([(converted[old][0], [(key, value_type, order[value] if value_type == REFERENCE else value)
                                    for key, value_type, value in converted[old][1]])
               for old in order], destination)


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    storyboard, source, destination = sys.argv[1:]
    views = {element.get('id'): element for element in ElementTree.parse(storyboard).iter("view")}
    os.makedirs(destination)
    for name in sorted(os.listdir(source)):
        if name.endswith('.nib'):
            convert(os.path.join(source, name), os.path.join(destination, name), views)
        else:
            with open(os.path.join(source, name), 'rb') as file:
                info = plistlib.load(file)
            with open(os.path.join(destination, name), 'wb') as file:
                plistlib.dump(info, file, fmt=plistlib.FMT_BINARY)


if __name__ == '__main__':
    main()
