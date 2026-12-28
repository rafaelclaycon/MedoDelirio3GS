//
//  EpisodeStore.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "EpisodeStore.h"
#import "Episode.h"

static NSString * const kProgressKey = @"episodeProgress";
static NSString * const kPlayedKey = @"playedEpisodeIds";

@interface EpisodeStore ()

// NSNumber by the id of the episode.
@property (strong, nonatomic) NSMutableDictionary *progress;
@property (strong, nonatomic) NSMutableSet *playedIds;

@end

@implementation EpisodeStore

@synthesize progress = _progress;
@synthesize playedIds = _playedIds;

+ (EpisodeStore *)sharedStore {
    static EpisodeStore *sharedStore = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedStore = [[self alloc] init];
    });
    return sharedStore;
}

- (id)init {
    self = [super init];
    if (self) {
        NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
        _progress = [[NSMutableDictionary alloc] initWithDictionary:[defaults dictionaryForKey:kProgressKey]];
        _playedIds = [[NSMutableSet alloc] initWithArray:[defaults arrayForKey:kPlayedKey]];
    }
    return self;
}

- (NSTimeInterval)progressOfEpisode:(Episode *)episode {
    return [[self.progress objectForKey:episode.episodeId] doubleValue];
}

- (void)saveProgress:(NSTimeInterval)progress ofEpisode:(Episode *)episode {
    if (progress < 1 || progress == [self progressOfEpisode:episode]) {
        return;
    }
    [self.progress setObject:[NSNumber numberWithDouble:progress] forKey:episode.episodeId];
    [[NSUserDefaults standardUserDefaults] setObject:self.progress forKey:kProgressKey];
}

- (BOOL)isEpisodePlayed:(Episode *)episode {
    return [self.playedIds containsObject:episode.episodeId];
}

- (void)markEpisodeAsPlayed:(Episode *)episode {
    [self.progress removeObjectForKey:episode.episodeId];
    [self.playedIds addObject:episode.episodeId];
    
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setObject:self.progress forKey:kProgressKey];
    [defaults setObject:[self.playedIds allObjects] forKey:kPlayedKey];
}

@end
