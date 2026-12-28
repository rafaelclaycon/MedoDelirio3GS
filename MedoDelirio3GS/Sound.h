//
//  Sound.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/1/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

// The same numbers as the modern app's SoundSortOption.
typedef enum {
    SoundSortOptionTitle = 0,
    SoundSortOptionAuthorName = 1,
    SoundSortOptionMostRecentFirst = 2,
    SoundSortOptionShortestFirst = 3,
    SoundSortOptionLongestFirst = 4
} SoundSortOption;

@interface Sound : NSObject {
    
    @public
    NSString *id;

    @public
    NSString *title;
    
    @public
    NSString *authorId;
    
    @public
    NSString *authorName;
    
    // Like 2023-09-13T00:00:00Z, so the alphabetical order is also the order in time.
    @public
    NSString *dateAdded;
    
    // In seconds.
    @public
    double duration;
    
    // Title and author without accents or capitals, filled in by prepareForSearchAndSorting.
    @private
    NSString *searchableText;
    
    // Without accents, also filled in by prepareForSearchAndSorting.
    @private
    NSString *sortableTitle;
    
    @private
    NSString *sortableAuthorName;
    
}

- (void)printGreeting;

// Call it once title and authorName are set.
- (void)prepareForSearchAndSorting;

// YES when every word is in the title or in the author's name. The words come from searchWordsFromText:.
- (BOOL)matchesSearchWords:(NSArray *)words;

+ (NSArray *)searchWordsFromText:(NSString *)text;

// Without accents or capitals.
+ (NSString *)foldedText:(NSString *)text;

// YES when every word is in the text, which comes from foldedText:.
+ (BOOL)foldedText:(NSString *)foldedText hasSearchWords:(NSArray *)words;

// Sounds that tie, like the ones added on the same day, stay in the order they came in.
+ (NSArray *)sortSounds:(NSArray *)sounds by:(SoundSortOption)option;

@end
