//
//  Sound.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/1/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import "Sound.h"

@interface Sound ()

+ (NSString *)foldedText:(NSString *)text;

@end

@implementation Sound

- (void)printGreeting {
    NSLog(@"Hello, %@!", title);
}

#pragma mark - Search

- (void)prepareForSearch {
    searchableText = [Sound foldedText:[NSString stringWithFormat:@"%@\n%@", title, authorName]];
}

- (BOOL)matchesSearchWords:(NSArray *)words {
    for (NSString *word in words) {
        if ([searchableText rangeOfString:word options:NSLiteralSearch].location == NSNotFound) {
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

@end
