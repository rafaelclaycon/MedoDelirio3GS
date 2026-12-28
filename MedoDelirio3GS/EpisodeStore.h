//
//  EpisodeStore.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

@class Episode;

// Remembers where each episode stopped and which ones were played to the end. Only used on the main thread.
@interface EpisodeStore : NSObject

+ (EpisodeStore *)sharedStore;

// In seconds. 0 when the episode wasn't started, or was already finished.
- (NSTimeInterval)progressOfEpisode:(Episode *)episode;
- (void)saveProgress:(NSTimeInterval)progress ofEpisode:(Episode *)episode;

- (BOOL)isEpisodePlayed:(Episode *)episode;

// The next time, it starts from the beginning.
- (void)markEpisodeAsPlayed:(Episode *)episode;

@end
