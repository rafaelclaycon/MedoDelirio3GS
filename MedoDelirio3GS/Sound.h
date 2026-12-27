//
//  Sound.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/1/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

@interface Sound : NSObject {
    
    @public
    NSString *id;

    @public
    NSString *title;
    
    @public
    NSString *authorId;
    
    @public
    NSString *authorName;
    
    // Title and author without accents or capitals, filled in by prepareForSearch.
    @private
    NSString *searchableText;
    
}

- (void)printGreeting;

// Call it once title and authorName are set.
- (void)prepareForSearch;

// YES when every word is in the title or in the author's name. The words come from searchWordsFromText:.
- (BOOL)matchesSearchWords:(NSArray *)words;

+ (NSArray *)searchWordsFromText:(NSString *)text;

@end
