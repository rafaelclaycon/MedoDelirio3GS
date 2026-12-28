//
//  SystemControls.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "SystemControls.h"
#import <AVFoundation/AVFoundation.h>
#import <AudioToolbox/AudioToolbox.h>
#import <MediaPlayer/MediaPlayer.h>
#import "Episode.h"
#import "EpisodePlayer.h"
#import "PodcastClient.h"

@interface SystemControls () <AVAudioSessionDelegate>

@property (nonatomic) BOOL wasInterrupted;
@property (nonatomic) UIBackgroundTaskIdentifier backgroundTask;

// The cover on the lock screen, and the address it came from.
@property (strong, nonatomic) MPMediaItemArtwork *artwork;
@property (strong, nonatomic) NSURL *artworkURL;

- (void)playerDidChange;
- (void)updateArtwork;
- (void)updateBackgroundTask;
- (void)endBackgroundTask;

@end

// Unplugging the headphones pauses, instead of going on out loud.
static void AudioRouteDidChange(void *userData, AudioSessionPropertyID property, UInt32 size, const void *data) {
    if (property != kAudioSessionProperty_AudioRouteChange) {
        return;
    }
    
    NSDictionary *change = (__bridge NSDictionary *)data;
    NSNumber *reason = [change objectForKey:[NSString stringWithUTF8String:kAudioSession_AudioRouteChangeKey_Reason]];
    if ([reason intValue] == kAudioSessionRouteChangeReason_OldDeviceUnavailable) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [[EpisodePlayer sharedPlayer] pause];
        });
    }
}

@implementation SystemControls

@synthesize wasInterrupted = _wasInterrupted;
@synthesize backgroundTask = _backgroundTask;
@synthesize artwork = _artwork;
@synthesize artworkURL = _artworkURL;

+ (SystemControls *)sharedControls {
    static SystemControls *sharedControls = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedControls = [[self alloc] init];
    });
    return sharedControls;
}

- (id)init {
    self = [super init];
    if (self) {
        _backgroundTask = UIBackgroundTaskInvalid;
    }
    return self;
}

- (void)start {
    // Everything plays even with the iPhone on silent, and the episodes also with the screen off.
    AVAudioSession *session = [AVAudioSession sharedInstance];
    [session setCategory:AVAudioSessionCategoryPlayback error:NULL];
    session.delegate = self;
    AudioSessionAddPropertyListener(kAudioSessionProperty_AudioRouteChange, AudioRouteDidChange, NULL);
    
    [[UIApplication sharedApplication] beginReceivingRemoteControlEvents];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(playerDidChange)
                                                 name:EpisodePlayerDidChangeNotification
                                               object:nil];
}

#pragma mark - Buttons

- (void)handleRemoteControlEvent:(UIEvent *)event {
    EpisodePlayer *player = [EpisodePlayer sharedPlayer];
    switch (event.subtype) {
        case UIEventSubtypeRemoteControlPlay:
            [player play];
            break;
        case UIEventSubtypeRemoteControlPause:
        case UIEventSubtypeRemoteControlStop:
            [player pause];
            break;
        case UIEventSubtypeRemoteControlTogglePlayPause:
            [player togglePlayPause];
            break;
            
        // iOS 5 only has the buttons that change songs, so they skip like the ones in the app.
        case UIEventSubtypeRemoteControlPreviousTrack:
            [player skipSeconds:-15];
            break;
        case UIEventSubtypeRemoteControlNextTrack:
            [player skipSeconds:30];
            break;
        default:
            break;
    }
}

#pragma mark - Lock screen

- (void)playerDidChange {
    [self updateBackgroundTask];
    
    EpisodePlayer *player = [EpisodePlayer sharedPlayer];
    Episode *episode = player.currentEpisode;
    if (!episode) {
        [MPNowPlayingInfoCenter defaultCenter].nowPlayingInfo = nil;
        return;
    }
    
    [self updateArtwork];
    
    float rate = player.state == EpisodeStatePlaying ? player.speed : 0;
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    [info setObject:episode.title forKey:MPMediaItemPropertyTitle];
    [info setObject:@"Medo e Delírio em Brasília" forKey:MPMediaItemPropertyArtist];
    [info setObject:[NSNumber numberWithDouble:player.duration] forKey:MPMediaItemPropertyPlaybackDuration];
    [info setObject:[NSNumber numberWithDouble:player.currentTime] forKey:MPNowPlayingInfoPropertyElapsedPlaybackTime];
    [info setObject:[NSNumber numberWithFloat:rate] forKey:MPNowPlayingInfoPropertyPlaybackRate];
    [info setValue:self.artwork forKey:MPMediaItemPropertyArtwork];
    [MPNowPlayingInfoCenter defaultCenter].nowPlayingInfo = info;
}

- (void)updateArtwork {
    Episode *episode = [EpisodePlayer sharedPlayer].currentEpisode;
    if (!episode.coverURL || [self.artworkURL isEqual:episode.coverURL]) {
        return;
    }
    
    self.artwork = nil;
    self.artworkURL = episode.coverURL;
    [[PodcastClient sharedClient] getCoverForEpisode:episode completion:^(UIImage *cover) {
        // Another episode started in the meantime.
        if (![self.artworkURL isEqual:episode.coverURL]) {
            return;
        }
        if (!cover) {
            self.artworkURL = nil;
            return;
        }
        
        self.artwork = [[MPMediaItemArtwork alloc] initWithImage:cover];
        
        // On the next turn, since a cover that is already in memory comes before getCoverForEpisode: returns.
        dispatch_async(dispatch_get_main_queue(), ^{
            [self playerDidChange];
        });
    }];
}

// In the background, iOS only keeps the app awake while there is sound, and there is none while it loads.
- (void)updateBackgroundTask {
    if ([EpisodePlayer sharedPlayer].state != EpisodeStateLoading) {
        [self endBackgroundTask];
    } else if (self.backgroundTask == UIBackgroundTaskInvalid) {
        self.backgroundTask = [[UIApplication sharedApplication] beginBackgroundTaskWithExpirationHandler:^{
            [[SystemControls sharedControls] endBackgroundTask];
        }];
    }
}

- (void)endBackgroundTask {
    if (self.backgroundTask != UIBackgroundTaskInvalid) {
        [[UIApplication sharedApplication] endBackgroundTask:self.backgroundTask];
        self.backgroundTask = UIBackgroundTaskInvalid;
    }
}

#pragma mark - Interruptions

// A phone call, for example. The episode comes back after it, and a vírgula, which stops by itself, doesn't.
- (void)beginInterruption {
    dispatch_async(dispatch_get_main_queue(), ^{
        EpisodePlayer *player = [EpisodePlayer sharedPlayer];
        self.wasInterrupted = player.state == EpisodeStatePlaying || player.state == EpisodeStateLoading;
        [player pause];
    });
}

- (void)endInterruptionWithFlags:(NSUInteger)flags {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.wasInterrupted && (flags & AVAudioSessionInterruptionFlags_ShouldResume)) {
            [[AVAudioSession sharedInstance] setActive:YES error:NULL];
            [[EpisodePlayer sharedPlayer] play];
        }
        self.wasInterrupted = NO;
    });
}

@end
