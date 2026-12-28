//
//  FeedParser.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

// Reads the podcast's RSS feed. Safe to use off the main thread.
@interface FeedParser : NSObject

// Gives an array of Episode, from the newest to the oldest, or nil when the data isn't a whole feed.
+ (NSArray *)episodesFromData:(NSData *)data;

@end
