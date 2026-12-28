//
//  Episode.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "Episode.h"
#import "Sound.h"

@interface Episode ()

// Without accents or capitals.
@property (copy, nonatomic) NSString *searchableTitle;

+ (NSDateFormatter *)formatterWithFormat:(NSString *)format;

@end

@implementation Episode

@synthesize episodeId = _episodeId;
@synthesize title = _title;
@synthesize date = _date;
@synthesize year = _year;
@synthesize duration = _duration;
@synthesize audioURL = _audioURL;
@synthesize coverURL = _coverURL;
@synthesize searchableTitle = _searchableTitle;

- (id)initWithId:(NSString *)episodeId
           title:(NSString *)title
            date:(NSDate *)date
            year:(NSInteger)year
        duration:(NSTimeInterval)duration
        audioURL:(NSURL *)audioURL
        coverURL:(NSURL *)coverURL {
    self = [super init];
    if (self) {
        _episodeId = [episodeId copy];
        _title = [title copy];
        _date = date;
        _year = year;
        _duration = duration;
        _audioURL = audioURL;
        _coverURL = coverURL;
        _searchableTitle = [Sound foldedText:title];
    }
    return self;
}

- (BOOL)matchesSearchWords:(NSArray *)words {
    return [Sound foldedText:self.searchableTitle hasSearchWords:words];
}

#pragma mark - Texts

+ (NSDateFormatter *)formatterWithFormat:(NSString *)format {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"pt_BR"];
    formatter.dateFormat = format;
    return formatter;
}

- (NSString *)shortDateText {
    static NSDateFormatter *formatter = nil;
    if (!formatter) {
        formatter = [Episode formatterWithFormat:@"d 'de' MMM"];
    }
    
    // Some versions of iOS end the month with a period.
    return [[formatter stringFromDate:self.date] stringByReplacingOccurrencesOfString:@"." withString:@""];
}

- (NSString *)longDateText {
    static NSDateFormatter *formatter = nil;
    if (!formatter) {
        formatter = [Episode formatterWithFormat:@"d 'de' MMMM 'de' yyyy"];
    }
    return [formatter stringFromDate:self.date];
}

+ (NSString *)minutesTextForDuration:(NSTimeInterval)duration {
    int minutes = MAX(1, (int)(duration / 60));
    if (minutes < 60) {
        return [NSString stringWithFormat:@"%d min", minutes];
    }
    if (minutes % 60 == 0) {
        return [NSString stringWithFormat:@"%d h", minutes / 60];
    }
    return [NSString stringWithFormat:@"%d h %d min", minutes / 60, minutes % 60];
}

+ (NSString *)clockTextForTime:(NSTimeInterval)time {
    int total = MAX(0, (int)time);
    if (total < 3600) {
        return [NSString stringWithFormat:@"%d:%02d", total / 60, total % 60];
    }
    return [NSString stringWithFormat:@"%d:%02d:%02d", total / 3600, total / 60 % 60, total % 60];
}

#pragma mark - Years

+ (NSArray *)groupEpisodesByYear:(NSArray *)episodes {
    NSMutableArray *years = [NSMutableArray array];
    NSMutableArray *current = nil;
    NSInteger currentYear = 0;
    for (Episode *episode in episodes) {
        if (!current || episode.year != currentYear) {
            current = [NSMutableArray array];
            currentYear = episode.year;
            [years addObject:current];
        }
        [current addObject:episode];
    }
    return years;
}

@end
