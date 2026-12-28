//
//  Episode.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

@interface Episode : NSObject

@property (copy, nonatomic, readonly) NSString *episodeId;
@property (copy, nonatomic, readonly) NSString *title;
@property (strong, nonatomic, readonly) NSDate *date;
@property (nonatomic, readonly) NSInteger year;

// In seconds.
@property (nonatomic, readonly) NSTimeInterval duration;

@property (strong, nonatomic, readonly) NSURL *audioURL;

// Can be nil.
@property (strong, nonatomic, readonly) NSURL *coverURL;

- (id)initWithId:(NSString *)episodeId
           title:(NSString *)title
            date:(NSDate *)date
            year:(NSInteger)year
        duration:(NSTimeInterval)duration
        audioURL:(NSURL *)audioURL
        coverURL:(NSURL *)coverURL;

// YES when every word is in the title. The words come from Sound's searchWordsFromText:.
- (BOOL)matchesSearchWords:(NSArray *)words;

// Like "9 de dez". Only for the main thread, as is longDateText.
- (NSString *)shortDateText;

// Like "9 de dezembro de 2026".
- (NSString *)longDateText;

// Like "51 min" or "1 h 12 min".
+ (NSString *)minutesTextForDuration:(NSTimeInterval)duration;

// Like "21:18" or "1:02:33".
+ (NSString *)clockTextForTime:(NSTimeInterval)time;

// Gives an array with an array of Episode for each year, keeping the order they came in.
// Expects them from the newest to the oldest.
+ (NSArray *)groupEpisodesByYear:(NSArray *)episodes;

@end
