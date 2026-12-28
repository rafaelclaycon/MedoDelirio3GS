//
//  EpisodePlayer.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "EpisodePlayer.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import "Episode.h"
#import "EpisodeStore.h"
#import "SoundListViewController.h"

NSString * const EpisodePlayerDidChangeNotification = @"EpisodePlayerDidChangeNotification";
NSString * const EpisodePlayerDidAdvanceNotification = @"EpisodePlayerDidAdvanceNotification";
NSString * const EpisodePlayerDidFailNotification = @"EpisodePlayerDidFailNotification";

static NSString * const kSpeedKey = @"episodePlaybackSpeed";

// Its address identifies what this class observes.
static char kObservationContext;

@interface EpisodePlayer ()

@property (strong, nonatomic, readwrite) Episode *currentEpisode;

// Both are nil when nothing was opened yet, or after an error. Each episode gets a new player.
@property (strong, nonatomic) AVPlayer *player;
@property (strong, nonatomic) AVPlayerItem *item;
@property (strong, nonatomic) id timeObserver;

// What the person wants. The internet may take a while to follow.
@property (nonatomic) BOOL wantsToPlay;

// There isn't enough audio to play yet.
@property (nonatomic) BOOL isWaiting;

// Where to go, while it's not there yet. Negative when there is nowhere to go.
@property (nonatomic) NSTimeInterval seekTarget;

// Goes up with every seek, to tell when one was replaced by another.
@property (nonatomic) NSUInteger seekCount;
@property (nonatomic) BOOL isSeeking;

+ (NSArray *)observedKeyPaths;
- (void)openAudio;
- (void)closeAudio;
- (void)update;
- (void)startSeekingIfNeeded;
- (void)didFinishSeek:(NSUInteger)seek;
- (void)failWithError:(NSError *)error;
- (void)playerDidAdvance;
- (void)notify;
- (void)performOnMainThreadForItem:(id)item block:(void (^)(void))block;

@end

@implementation EpisodePlayer

@synthesize currentEpisode = _currentEpisode;
@synthesize player = _player;
@synthesize item = _item;
@synthesize timeObserver = _timeObserver;
@synthesize wantsToPlay = _wantsToPlay;
@synthesize isWaiting = _isWaiting;
@synthesize seekTarget = _seekTarget;
@synthesize seekCount = _seekCount;
@synthesize isSeeking = _isSeeking;

+ (EpisodePlayer *)sharedPlayer {
    static EpisodePlayer *sharedPlayer = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedPlayer = [[self alloc] init];
    });
    return sharedPlayer;
}

- (id)init {
    self = [super init];
    if (self) {
        _seekTarget = -1;
    }
    return self;
}

#pragma mark - State

- (EpisodeState)state {
    if (!self.currentEpisode) {
        return EpisodeStateStopped;
    }
    if (!self.wantsToPlay) {
        return EpisodeStatePaused;
    }
    return self.isWaiting ? EpisodeStateLoading : EpisodeStatePlaying;
}

- (EpisodeState)stateOfEpisode:(Episode *)episode {
    // The list may have been downloaded again since it started.
    return [episode.episodeId isEqualToString:self.currentEpisode.episodeId] ? self.state : EpisodeStateStopped;
}

- (NSTimeInterval)currentTime {
    if (self.seekTarget >= 0) {
        return self.seekTarget;
    }
    if (!self.item) {
        return 0;
    }
    
    // Not a number while the audio isn't ready.
    NSTimeInterval time = CMTimeGetSeconds(self.player.currentTime);
    return isfinite(time) ? MAX(0, time) : 0;
}

- (NSTimeInterval)duration {
    if (self.item) {
        NSTimeInterval duration = CMTimeGetSeconds(self.item.duration);
        if (isfinite(duration) && duration > 0) {
            return duration;
        }
    }
    return self.currentEpisode.duration;
}

#pragma mark - Speed

// The ones that iOS 5 can play without changing the voices, which are fewer than the modern app's.
+ (NSArray *)speeds {
    return [NSArray arrayWithObjects:
            [NSNumber numberWithFloat:0.5],
            [NSNumber numberWithFloat:1],
            [NSNumber numberWithFloat:1.25],
            [NSNumber numberWithFloat:1.5],
            [NSNumber numberWithFloat:2],
            nil];
}

+ (NSString *)textForSpeed:(float)speed {
    return [NSString stringWithFormat:@"%gx", speed];
}

- (float)speed {
    float speed = [[NSUserDefaults standardUserDefaults] floatForKey:kSpeedKey];
    return [[EpisodePlayer speeds] containsObject:[NSNumber numberWithFloat:speed]] ? speed : 1;
}

- (void)setSpeed:(float)speed {
    [[NSUserDefaults standardUserDefaults] setFloat:speed forKey:kSpeedKey];
    [self update];
    [self notify];
}

#pragma mark - Controls

- (void)openEpisode:(Episode *)episode {
    if ([episode.episodeId isEqualToString:self.currentEpisode.episodeId]) {
        return;
    }
    
    [self stop];
    self.currentEpisode = episode;
    [self play];
}

- (void)togglePlayPause {
    if (self.wantsToPlay) {
        [self pause];
    } else {
        [self play];
    }
}

- (void)play {
    if (!self.currentEpisode || self.wantsToPlay) {
        return;
    }
    
    [SoundListViewController stopPlayingAnyList];
    self.wantsToPlay = YES;
    if (!self.item) {
        [self openAudio];
    }
    [self update];
    [self notify];
}

- (void)pause {
    if (!self.wantsToPlay) {
        return;
    }
    
    self.wantsToPlay = NO;
    [self.player pause];
    [self saveProgress];
    [self notify];
}

- (void)skipSeconds:(NSTimeInterval)seconds {
    [self seekToTime:self.currentTime + seconds];
}

- (void)seekToTime:(NSTimeInterval)time {
    if (!self.currentEpisode) {
        return;
    }
    
    // The very end is left for the audio to reach by itself.
    self.seekTarget = MIN(MAX(0, time), MAX(0, self.duration - 1));
    self.seekCount++;
    self.isSeeking = NO;
    [self update];
    [self saveProgress];
    [self notify];
}

- (void)stop {
    if (!self.currentEpisode) {
        return;
    }
    
    [self saveProgress];
    self.wantsToPlay = NO;
    [self closeAudio];
    self.seekTarget = -1;
    self.currentEpisode = nil;
    [self notify];
}

- (void)saveProgress {
    // With nothing open, the player doesn't know the time.
    if (self.currentEpisode && (self.item || self.seekTarget >= 0)) {
        [[EpisodeStore sharedStore] saveProgress:self.currentTime ofEpisode:self.currentEpisode];
    }
}

#pragma mark - Audio

+ (NSArray *)observedKeyPaths {
    return [NSArray arrayWithObjects:@"status", @"playbackLikelyToKeepUp", @"playbackBufferEmpty", @"playbackBufferFull", nil];
}

- (void)openAudio {
    self.item = [AVPlayerItem playerItemWithURL:self.currentEpisode.audioURL];
    for (NSString *keyPath in [EpisodePlayer observedKeyPaths]) {
        [self.item addObserver:self forKeyPath:keyPath options:0 context:&kObservationContext];
    }
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(itemDidEnd:) name:AVPlayerItemDidPlayToEndTimeNotification object:self.item];
    [center addObserver:self selector:@selector(itemDidFail:) name:AVPlayerItemFailedToPlayToEndTimeNotification object:self.item];
    
    self.isWaiting = YES;
    if (self.seekTarget < 0) {
        NSTimeInterval progress = [[EpisodeStore sharedStore] progressOfEpisode:self.currentEpisode];
        self.seekTarget = progress > 0 ? progress : -1;
    }
    
    self.player = [AVPlayer playerWithPlayerItem:self.item];
    __weak EpisodePlayer *weakSelf = self;
    self.timeObserver = [self.player addPeriodicTimeObserverForInterval:CMTimeMake(1, 1) queue:dispatch_get_main_queue() usingBlock:^(CMTime time) {
        [weakSelf playerDidAdvance];
    }];
}

- (void)closeAudio {
    if (!self.item) {
        return;
    }
    
    for (NSString *keyPath in [EpisodePlayer observedKeyPaths]) {
        [self.item removeObserver:self forKeyPath:keyPath];
    }
    [[NSNotificationCenter defaultCenter] removeObserver:self name:nil object:self.item];
    [self.player removeTimeObserver:self.timeObserver];
    
    self.seekCount++;
    self.isSeeking = NO;
    self.isWaiting = NO;
    [self.player pause];
    self.timeObserver = nil;
    self.player = nil;
    self.item = nil;
}

// Makes the player do what the person wants, as far as the internet allows.
- (void)update {
    if (!self.item) {
        return;
    }
    if (self.item.status == AVPlayerItemStatusFailed) {
        [self failWithError:self.item.error];
        return;
    }
    
    EpisodeState oldState = self.state;
    if (self.item.status == AVPlayerItemStatusReadyToPlay) {
        [self startSeekingIfNeeded];
        
        // Seeking to where it stopped comes before the first sound.
        if ((self.item.playbackLikelyToKeepUp || self.item.playbackBufferFull) && self.seekTarget < 0) {
            self.isWaiting = NO;
        } else if (self.item.playbackBufferEmpty) {
            self.isWaiting = YES;
        }
    }
    
    float rate = self.wantsToPlay && !self.isWaiting ? self.speed : 0;
    if (self.player.rate != rate) {
        self.player.rate = rate;
    }
    if (self.state != oldState) {
        [self notify];
    }
}

- (void)startSeekingIfNeeded {
    if (self.seekTarget < 0 || self.isSeeking) {
        return;
    }
    
    self.isSeeking = YES;
    NSUInteger seek = self.seekCount;
    __weak EpisodePlayer *weakSelf = self;
    [self.player seekToTime:CMTimeMakeWithSeconds(self.seekTarget, 600) completionHandler:^(BOOL finished) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf didFinishSeek:seek];
        });
    }];
}

- (void)didFinishSeek:(NSUInteger)seek {
    // Replaced by another one, or by another episode.
    if (seek != self.seekCount) {
        return;
    }
    
    self.isSeeking = NO;
    self.seekTarget = -1;
    [self update];
    [self notify];
}

- (void)failWithError:(NSError *)error {
    NSLog(@"Error playing an episode: %@", error);
    
    [self saveProgress];
    NSTimeInterval time = self.currentTime;
    self.seekTarget = time > 0 ? time : -1;
    self.wantsToPlay = NO;
    [self closeAudio];
    [self notify];
    [[NSNotificationCenter defaultCenter] postNotificationName:EpisodePlayerDidFailNotification object:self];
}

#pragma mark - Audio events

- (void)observeValueForKeyPath:(NSString *)keyPath ofObject:(id)object change:(NSDictionary *)change context:(void *)context {
    if (context != &kObservationContext) {
        [super observeValueForKeyPath:keyPath ofObject:object change:change context:context];
        return;
    }
    
    [self performOnMainThreadForItem:object block:^{
        [self update];
    }];
}

- (void)itemDidEnd:(NSNotification *)notification {
    [self performOnMainThreadForItem:notification.object block:^{
        Episode *episode = self.currentEpisode;
        [self stop];
        [[EpisodeStore sharedStore] markEpisodeAsPlayed:episode];
        [self notify];
    }];
}

- (void)itemDidFail:(NSNotification *)notification {
    // AVPlayerItemFailedToPlayToEndTimeErrorKey only came in iOS 6.
    [self performOnMainThreadForItem:notification.object block:^{
        [self failWithError:self.item.error];
    }];
}

// Skips the events of an audio that was already closed.
- (void)performOnMainThreadForItem:(id)item block:(void (^)(void))block {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (item == self.item) {
            block();
        }
    });
}

- (void)playerDidAdvance {
    if (self.state != EpisodeStatePlaying) {
        return;
    }
    
    if ((int)self.currentTime % 10 == 0) {
        [self saveProgress];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:EpisodePlayerDidAdvanceNotification object:self];
}

- (void)notify {
    [[NSNotificationCenter defaultCenter] postNotificationName:EpisodePlayerDidChangeNotification object:self];
}

@end
