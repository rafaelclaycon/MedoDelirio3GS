//
//  Sound.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/1/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import "Sound.h"

@interface Sound ()

+ (NSComparisonResult)compareDuration:(double)first to:(double)second;

@end

@implementation Sound

- (void)printGreeting {
    NSLog(@"Hello, %@!", title);
}

#pragma mark - Search

- (void)prepareForSearchAndSorting {
    searchableText = [Sound foldedText:[NSString stringWithFormat:@"%@\n%@", title, authorName]];
    sortableTitle = [title stringByFoldingWithOptions:NSDiacriticInsensitiveSearch locale:nil];
    sortableAuthorName = [authorName stringByFoldingWithOptions:NSDiacriticInsensitiveSearch locale:nil];
}

- (BOOL)matchesSearchWords:(NSArray *)words {
    return [Sound foldedText:searchableText hasSearchWords:words];
}

+ (BOOL)foldedText:(NSString *)foldedText hasSearchWords:(NSArray *)words {
    for (NSString *word in words) {
        if ([foldedText rangeOfString:word options:NSLiteralSearch].location == NSNotFound) {
            return NO;
        }
    }
    return YES;
}

+ (NSArray *)searchWordsFromText:(NSString *)text {
    NSArray *words = [[self foldedText:text] componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    return [words filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"length > 0"]];
}

+ (NSString *)foldedText:(NSString *)text {
    return [text stringByFoldingWithOptions:(NSCaseInsensitiveSearch | NSDiacriticInsensitiveSearch) locale:nil];
}

#pragma mark - Sorting

+ (NSArray *)sortSounds:(NSArray *)sounds by:(SoundSortOption)option {
    return [sounds sortedArrayWithOptions:NSSortStable usingComparator:^NSComparisonResult(Sound *a, Sound *b) {
        switch (option) {
            // Literal, like the modern app, which puts capitals before lowercase letters.
            case SoundSortOptionTitle:
                return [a->sortableTitle compare:b->sortableTitle options:NSLiteralSearch];
            case SoundSortOptionAuthorName:
                return [a->sortableAuthorName compare:b->sortableAuthorName options:NSLiteralSearch];
            case SoundSortOptionMostRecentFirst:
                return [b->dateAdded compare:a->dateAdded options:NSLiteralSearch];
            case SoundSortOptionShortestFirst:
                return [Sound compareDuration:a->duration to:b->duration];
            case SoundSortOptionLongestFirst:
                return [Sound compareDuration:b->duration to:a->duration];
        }
        return NSOrderedSame;
    }];
}

+ (NSComparisonResult)compareDuration:(double)first to:(double)second {
    if (first < second) {
        return NSOrderedAscending;
    }
    return (first > second) ? NSOrderedDescending : NSOrderedSame;
}

@end
