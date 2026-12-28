//
//  EpisodePlayer.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

@class Episode;

// Posted when the episode, its state, its speed or its position changes.
extern NSString * const EpisodePlayerDidChangeNotification;

// Posted every second while an episode plays.
extern NSString * const EpisodePlayerDidAdvanceNotification;

// Posted when an episode can't go on. It stays paused, and playing it tries again.
extern NSString * const EpisodePlayerDidFailNotification;

typedef enum {
    EpisodeStateStopped,
    EpisodeStateLoading,
    EpisodeStatePlaying,
    EpisodeStatePaused
} EpisodeState;

// Plays one episode at a time for the whole app, straight from the internet.
// Only used on the main thread, which is also where it posts the notifications.
@interface EpisodePlayer : NSObject

+ (EpisodePlayer *)sharedPlayer;

// NSNumber with each speed that can be chosen, from the slowest to the fastest.
+ (NSArray *)speeds;

// Like "1.5x".
+ (NSString *)textForSpeed:(float)speed;

// Nil when stopped.
@property (strong, nonatomic, readonly) Episode *currentEpisode;

@property (nonatomic, readonly) EpisodeState state;

// Stopped for every episode but the current one.
- (EpisodeState)stateOfEpisode:(Episode *)episode;

// In seconds.
@property (nonatomic, readonly) NSTimeInterval currentTime;

// In seconds. The feed's until the audio itself tells.
@property (nonatomic, readonly) NSTimeInterval duration;

// Remembered for the next episodes.
@property (nonatomic) float speed;

// Plays the episode from where it stopped. Does nothing when it's already the current one.
- (void)openEpisode:(Episode *)episode;

- (void)play;
- (void)pause;
- (void)togglePlayPause;
- (void)seekToTime:(NSTimeInterval)time;

// Negative to go back.
- (void)skipSeconds:(NSTimeInterval)seconds;

- (void)stop;

// Also called when the app leaves the screen.
- (void)saveProgress;

@end
