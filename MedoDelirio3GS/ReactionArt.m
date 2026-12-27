//
//  ReactionArt.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "ReactionArt.h"
#import <ImageIO/ImageIO.h>
#import "Reaction.h"

static const CGFloat kCornerRadius = 12;
static const CGFloat kTitleMargin = 8;

@interface ReactionArt ()

+ (void)drawBackgroundForReaction:(Reaction *)reaction inRect:(CGRect)rect;
+ (void)drawPhoto:(UIImage *)photo fillingRect:(CGRect)rect;
+ (void)drawShineInRect:(CGRect)rect;
+ (void)drawTitle:(NSString *)title inRect:(CGRect)rect;
+ (void)drawGradientFrom:(UIColor *)top to:(UIColor *)bottom inRect:(CGRect)rect;

@end

@implementation ReactionArt

+ (CGSize)cardSize {
    // Two fit side by side on the iPhone, and three when it's turned.
    return CGSizeMake(142, 100);
}

+ (UIImage *)cardForReaction:(Reaction *)reaction photo:(UIImage *)photo {
    CGSize size = [self cardSize];
    UIGraphicsBeginImageContextWithOptions(size, NO, 0);
    CGContextRef context = UIGraphicsGetCurrentContext();
    
    // A white line under the card, so that it looks pressed into the background.
    CGRect card = CGRectMake(0, 0, size.width, size.height - 1);
    [[UIColor colorWithWhite:1 alpha:0.8] setFill];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectOffset(card, 0, 1) cornerRadius:kCornerRadius] fill];
    
    CGContextSaveGState(context);
    [[UIBezierPath bezierPathWithRoundedRect:card cornerRadius:kCornerRadius] addClip];
    [self drawBackgroundForReaction:reaction inRect:card];
    if (photo) {
        [self drawPhoto:photo fillingRect:card];
        [[UIColor colorWithWhite:0 alpha:0.4] setFill];
        UIRectFillUsingBlendMode(card, kCGBlendModeNormal);
    }
    [self drawShineInRect:card];
    CGContextRestoreGState(context);
    
    [[UIColor colorWithWhite:0 alpha:0.5] setStroke];
    [[UIBezierPath bezierPathWithRoundedRect:CGRectInset(card, 0.5, 0.5) cornerRadius:kCornerRadius - 0.5] stroke];
    
    [self drawTitle:reaction.title inRect:CGRectInset(card, kTitleMargin, kTitleMargin)];
    
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

+ (UIImage *)backgroundForReaction:(Reaction *)reaction size:(CGSize)size {
    UIGraphicsBeginImageContextWithOptions(size, YES, 0);
    [self drawBackgroundForReaction:reaction inRect:CGRectMake(0, 0, size.width, size.height)];
    UIImage *image = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return image;
}

+ (UIImage *)photoWithData:(NSData *)data pixelWidth:(CGFloat)pixelWidth {
    CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
    if (!source) {
        return nil;
    }
    
    UIImage *photo = nil;
    NSDictionary *properties = (__bridge_transfer NSDictionary *)CGImageSourceCopyPropertiesAtIndex(source, 0, NULL);
    CGFloat width = [[properties objectForKey:(__bridge id)kCGImagePropertyPixelWidth] floatValue];
    CGFloat height = [[properties objectForKey:(__bridge id)kCGImagePropertyPixelHeight] floatValue];
    if (width > 0 && height > 0) {
        // The limit is for the longest side, and in a tall photo that isn't the width.
        CGFloat longestSide = MAX(width, height) * MIN(1, pixelWidth / width);
        NSDictionary *options = [NSDictionary dictionaryWithObjectsAndKeys:
                                 (__bridge id)kCFBooleanTrue, (__bridge id)kCGImageSourceCreateThumbnailFromImageAlways,
                                 (__bridge id)kCFBooleanTrue, (__bridge id)kCGImageSourceCreateThumbnailWithTransform,
                                 [NSNumber numberWithInteger:(NSInteger)ceilf(longestSide)], (__bridge id)kCGImageSourceThumbnailMaxPixelSize,
                                 nil];
        CGImageRef image = CGImageSourceCreateThumbnailAtIndex(source, 0, (__bridge CFDictionaryRef)options);
        if (image) {
            photo = [UIImage imageWithCGImage:image];
            CGImageRelease(image);
        }
    }
    CFRelease(source);
    return photo;
}

#pragma mark - Private

+ (void)drawBackgroundForReaction:(Reaction *)reaction inRect:(CGRect)rect {
    // Goes around the color wheel in big steps, so that neighbors look different.
    CGFloat hue = (reaction.position * 5 % 12) / 12.0;
    UIColor *top = [UIColor colorWithHue:hue saturation:0.55 brightness:0.65 alpha:1];
    UIColor *bottom = [UIColor colorWithHue:hue saturation:0.7 brightness:0.4 alpha:1];
    [self drawGradientFrom:top to:bottom inRect:rect];
}

+ (void)drawPhoto:(UIImage *)photo fillingRect:(CGRect)rect {
    CGFloat scale = MAX(rect.size.width / photo.size.width, rect.size.height / photo.size.height);
    CGSize size = CGSizeMake(photo.size.width * scale, photo.size.height * scale);
    [photo drawInRect:CGRectMake(CGRectGetMidX(rect) - size.width / 2, CGRectGetMidY(rect) - size.height / 2, size.width, size.height)];
}

// The same curved light as the icons on the Home Screen.
+ (void)drawShineInRect:(CGRect)rect {
    CGRect light = CGRectMake(rect.origin.x - rect.size.width * 0.25, rect.origin.y - rect.size.height * 0.6,
                              rect.size.width * 1.5, rect.size.height * 1.05);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSaveGState(context);
    [[UIBezierPath bezierPathWithOvalInRect:light] addClip];
    UIColor *top = [UIColor colorWithWhite:1 alpha:0.4];
    UIColor *bottom = [UIColor colorWithWhite:1 alpha:0.1];
    [self drawGradientFrom:top to:bottom inRect:CGRectIntersection(light, rect)];
    CGContextRestoreGState(context);
}

+ (void)drawTitle:(NSString *)title inRect:(CGRect)rect {
    // The largest size that fits without breaking a word in two.
    UIFont *font = nil;
    CGSize size = CGSizeZero;
    for (CGFloat fontSize = 24; fontSize >= 12; fontSize--) {
        font = [UIFont boldSystemFontOfSize:fontSize];
        
        CGFloat widestWord = 0;
        for (NSString *word in [title componentsSeparatedByString:@" "]) {
            widestWord = MAX(widestWord, [word sizeWithFont:font].width);
        }
        
        size = [title sizeWithFont:font constrainedToSize:CGSizeMake(rect.size.width, CGFLOAT_MAX) lineBreakMode:UILineBreakModeWordWrap];
        if (widestWord <= rect.size.width && size.height <= rect.size.height) {
            break;
        }
    }
    
    CGFloat height = MIN(size.height, rect.size.height);
    CGRect titleRect = CGRectMake(rect.origin.x, floorf(CGRectGetMidY(rect) - height / 2), rect.size.width, height);
    
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSaveGState(context);
    CGContextSetShadowWithColor(context, CGSizeMake(0, 2), 4, [UIColor blackColor].CGColor);
    [[UIColor whiteColor] set];
    [title drawInRect:titleRect withFont:font lineBreakMode:UILineBreakModeWordWrap alignment:UITextAlignmentCenter];
    CGContextRestoreGState(context);
}

+ (void)drawGradientFrom:(UIColor *)top to:(UIColor *)bottom inRect:(CGRect)rect {
    NSArray *colors = [NSArray arrayWithObjects:(__bridge id)top.CGColor, (__bridge id)bottom.CGColor, nil];
    CGGradientRef gradient = CGGradientCreateWithColors(NULL, (__bridge CFArrayRef)colors, NULL);
    CGContextRef context = UIGraphicsGetCurrentContext();
    CGContextSaveGState(context);
    CGContextClipToRect(context, rect);
    CGContextDrawLinearGradient(context, gradient, CGPointMake(0, CGRectGetMinY(rect)), CGPointMake(0, CGRectGetMaxY(rect)), 0);
    CGContextRestoreGState(context);
    CGGradientRelease(gradient);
}

@end
