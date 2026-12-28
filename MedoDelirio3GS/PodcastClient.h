//
//  PodcastClient.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class Episode;

// Gets the list of episodes and their covers. Every completion block runs on the main thread.
@interface PodcastClient : NSObject

+ (PodcastClient *)sharedClient;

// Gives an array of Episode from the last download, or nil if there is none.
- (void)getSavedEpisodes:(void (^)(NSArray *episodes))completion;

// Gives an array of Episode, from the newest to the oldest.
- (void)downloadEpisodes:(void (^)(NSArray *episodes, NSError *error))completion;

// Gives the cover, as wide as the screen, downloading it only the first time.
// Gives nil when it can't be downloaded or iOS can't read it.
- (void)getCoverForEpisode:(Episode *)episode completion:(void (^)(UIImage *cover))completion;

@end
