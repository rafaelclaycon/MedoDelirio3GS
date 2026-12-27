//
//  MD3APIClient.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/6/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import "MD3APIClient.h"
#import "Reaction.h"
#import "ReactionArt.h"
#import "Sound.h"

// Plain HTTP on purpose: the server's HTTPS doesn't accept the TLS versions iOS 5 uses by default.
static NSString * const kBaseURL = @"http://medodelirioios.com:8080/";

@interface MD3APIClient ()

// Answers are parsed here, off the main thread, so the app doesn't freeze on an older iPhone.
@property (strong, nonatomic) NSOperationQueue *queue;

// Photos come a few at a time, so that an older iPhone doesn't choke on all of them at once.
@property (strong, nonatomic) NSOperationQueue *photoQueue;

// Both are only used on the main thread.
@property (strong, nonatomic) NSArray *sounds;
@property (strong, nonatomic) NSMutableArray *soundsCompletions;

- (void)getDataAtPath:(NSString *)path completion:(void (^)(NSData *data, NSError *error))completion;
- (void)getArrayAtPath:(NSString *)path completion:(void (^)(NSArray *array, NSError *error))completion;
- (NSString *)cachedAudioPathForSound:(Sound *)sound;
- (NSArray *)soundsFromArray:(NSArray *)soundsData authors:(NSArray *)authorsData;
- (NSURL *)photoURLForReaction:(Reaction *)reaction pixelWidth:(NSInteger)pixelWidth;
- (NSString *)cachedPhotoPathForReaction:(Reaction *)reaction;

@end

@implementation MD3APIClient

@synthesize queue = _queue;
@synthesize photoQueue = _photoQueue;
@synthesize sounds = _sounds;
@synthesize soundsCompletions = _soundsCompletions;

+ (MD3APIClient*)sharedClient {
    static MD3APIClient *sharedClient = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedClient = [[self alloc] init];
    });
    return sharedClient;
}

- (id)init {
    self = [super init];
    if (self) {
        _queue = [[NSOperationQueue alloc] init];
        _photoQueue = [[NSOperationQueue alloc] init];
        _photoQueue.maxConcurrentOperationCount = 3;
    }
    return self;
}

- (void)getSounds:(void (^)(NSArray *, NSError *))completion {
    if (self.sounds) {
        completion(self.sounds, nil);
        return;
    }
    
    // Whoever asks while they are downloading waits for the same answer.
    if (self.soundsCompletions) {
        [self.soundsCompletions addObject:[completion copy]];
        return;
    }
    self.soundsCompletions = [NSMutableArray arrayWithObject:[completion copy]];
    
    void (^finish)(NSArray *, NSError *) = ^(NSArray *sounds, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            NSArray *completions = self.soundsCompletions;
            self.soundsCompletions = nil;
            self.sounds = sounds;
            for (NSUInteger i = 0; i < [completions count]; i++) {
                void (^waiting)(NSArray *, NSError *) = [completions objectAtIndex:i];
                waiting(sounds, error);
            }
        });
    };
    
    [self getArrayAtPath:@"api/v3/all-authors" completion:^(NSArray *authorsData, NSError *authorsError) {
        if (authorsError) {
            finish(nil, authorsError);
            return;
        }
        
        [self getArrayAtPath:@"api/v3/all-sounds" completion:^(NSArray *soundsData, NSError *soundsError) {
            if (soundsError) {
                finish(nil, soundsError);
                return;
            }
            
            finish([self soundsFromArray:soundsData authors:authorsData], nil);
        }];
    }];
}

- (void)getAudioForSound:(Sound *)sound completion:(void (^)(NSData *, NSError *))completion {
    void (^finish)(NSData *, NSError *) = ^(NSData *audio, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(audio, error);
            }
        });
    };
    
    NSString *cachedPath = [self cachedAudioPathForSound:sound];
    NSData *cachedAudio = [NSData dataWithContentsOfFile:cachedPath];
    if (cachedAudio) {
        finish(cachedAudio, nil);
        return;
    }
    
    [self getDataAtPath:[NSString stringWithFormat:@"sounds/%@.mp3", sound->id] completion:^(NSData *audio, NSError *error) {
        if (audio) {
            [[NSFileManager defaultManager] createDirectoryAtPath:[cachedPath stringByDeletingLastPathComponent]
                                      withIntermediateDirectories:YES
                                                       attributes:nil
                                                            error:NULL];
            [audio writeToFile:cachedPath atomically:YES];
        }
        finish(audio, error);
    }];
}

- (void)getReactions:(void (^)(NSArray *, NSError *))completion {
    [self getArrayAtPath:@"api/v4/reactions" completion:^(NSArray *reactionsData, NSError *error) {
        NSMutableArray *reactions = nil;
        if (!error) {
            reactions = [NSMutableArray arrayWithCapacity:[reactionsData count]];
            for (NSDictionary *data in reactionsData) {
                [reactions addObject:[[Reaction alloc] initWithDictionary:data]];
            }
            [reactions sortUsingDescriptors:[NSArray arrayWithObject:[NSSortDescriptor sortDescriptorWithKey:@"position" ascending:YES]]];
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(reactions, error);
        });
    }];
}

- (void)getSoundsForReaction:(Reaction *)reaction completion:(void (^)(NSArray *, NSError *))completion {
    // The server only tells which sounds they are. Their titles and authors come from the full list.
    [self getSounds:^(NSArray *allSounds, NSError *soundsError) {
        if (soundsError) {
            completion(nil, soundsError);
            return;
        }
        
        [self getArrayAtPath:[NSString stringWithFormat:@"api/v4/reaction-sounds/%@", reaction.reactionId] completion:^(NSArray *itemsData, NSError *itemsError) {
            NSMutableArray *sounds = nil;
            if (!itemsError) {
                NSMutableDictionary *soundsById = [NSMutableDictionary dictionaryWithCapacity:[allSounds count]];
                for (Sound *sound in allSounds) {
                    [soundsById setObject:sound forKey:sound->id];
                }
                
                NSArray *byPosition = [NSArray arrayWithObject:[NSSortDescriptor sortDescriptorWithKey:@"position" ascending:YES]];
                sounds = [NSMutableArray arrayWithCapacity:[itemsData count]];
                for (NSDictionary *item in [itemsData sortedArrayUsingDescriptors:byPosition]) {
                    // Reactions can also have songs, and this app doesn't know them.
                    Sound *sound = [soundsById objectForKey:[item objectForKey:@"soundId"]];
                    if (sound) {
                        [sounds addObject:sound];
                    }
                }
            }
            
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(sounds, itemsError);
            });
        }];
    }];
}

- (void)getPhotoForReaction:(Reaction *)reaction completion:(void (^)(UIImage *))completion {
    CGFloat pixelWidth = 320 * [UIScreen mainScreen].scale;
    NSURL *url = [self photoURLForReaction:reaction pixelWidth:pixelWidth];
    NSString *cachedPath = [self cachedPhotoPathForReaction:reaction];
    
    // Using self in this block would be an error in Xcode 4.2, because self owns the queue.
    [self.photoQueue addOperationWithBlock:^{
        UIImage *photo = [UIImage imageWithContentsOfFile:cachedPath];
        if (!photo) {
            NSURLRequest *request = [NSURLRequest requestWithURL:url
                                                     cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                 timeoutInterval:30];
            NSURLResponse *response = nil;
            NSError *error = nil;
            NSData *data = [NSURLConnection sendSynchronousRequest:request returningResponse:&response error:&error];
            if (data && [(NSHTTPURLResponse *)response statusCode] == 200) {
                photo = [ReactionArt photoWithData:data pixelWidth:pixelWidth];
            }
            
            if (photo) {
                [[NSFileManager defaultManager] createDirectoryAtPath:[cachedPath stringByDeletingLastPathComponent]
                                          withIntermediateDirectories:YES
                                                           attributes:nil
                                                                error:NULL];
                [UIImageJPEGRepresentation(photo, 0.8) writeToFile:cachedPath atomically:YES];
            } else {
                NSLog(@"No photo for %@: %@", reaction.title, error);
            }
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(photo);
        });
    }];
}

#pragma mark - Private

- (NSURL *)photoURLForReaction:(Reaction *)reaction pixelWidth:(NSInteger)pixelWidth {
    NSURL *url = [NSURL URLWithString:reaction.imageAddress];
    
    // Our own server.
    if ([url.host isEqualToString:@"api.medodelirioios.com"]) {
        return [NSURL URLWithString:[kBaseURL stringByAppendingString:[url.path substringFromIndex:1]]];
    }
    
    // Unsplash makes smaller versions, and the originals can have 3 MB.
    if ([url.host isEqualToString:@"images.unsplash.com"]) {
        return [NSURL URLWithString:[NSString stringWithFormat:@"http://images.unsplash.com%@?w=%d&q=70&fm=jpg", url.path, (int)pixelWidth]];
    }
    
    // iOS 5 can't open many of today's secure sites. The ones that insist on HTTPS redirect to it anyway.
    if ([url.scheme isEqualToString:@"https"]) {
        return [NSURL URLWithString:[@"http" stringByAppendingString:[reaction.imageAddress substringFromIndex:[@"https" length]]]];
    }
    return url;
}

// In Caches, so iOS can clear the files when it needs the space.
// Has the name of the original file, so that a reaction with a new photo downloads it.
- (NSString *)cachedPhotoPathForReaction:(Reaction *)reaction {
    NSString *caches = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
    NSString *originalName = [[[NSURL URLWithString:reaction.imageAddress] path] lastPathComponent];
    NSString *fileName = [NSString stringWithFormat:@"%@-%@.jpg", reaction.reactionId, originalName];
    return [[caches stringByAppendingPathComponent:@"Reactions"] stringByAppendingPathComponent:fileName];
}

// In Caches, so iOS can clear the files when it needs the space.
- (NSString *)cachedAudioPathForSound:(Sound *)sound {
    NSString *caches = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
    NSString *fileName = [NSString stringWithFormat:@"%@.mp3", sound->id];
    return [[caches stringByAppendingPathComponent:@"Sounds"] stringByAppendingPathComponent:fileName];
}

- (void)getDataAtPath:(NSString *)path completion:(void (^)(NSData *, NSError *))completion {
    NSURL *url = [NSURL URLWithString:[kBaseURL stringByAppendingString:path]];
    
    [NSURLConnection sendAsynchronousRequest:[NSURLRequest requestWithURL:url]
                                       queue:self.queue
                           completionHandler:^(NSURLResponse *response, NSData *data, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        
        NSInteger status = [(NSHTTPURLResponse *)response statusCode];
        if (status != 200 || [data length] == 0) {
            NSInteger code = (status == 404) ? NSURLErrorFileDoesNotExist : NSURLErrorBadServerResponse;
            completion(nil, [NSError errorWithDomain:NSURLErrorDomain code:code userInfo:nil]);
            return;
        }
        
        completion(data, nil);
    }];
}

- (void)getArrayAtPath:(NSString *)path completion:(void (^)(NSArray *, NSError *))completion {
    [self getDataAtPath:path completion:^(NSData *data, NSError *error) {
        if (error) {
            completion(nil, error);
            return;
        }
        
        NSError *jsonError = nil;
        id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (![json isKindOfClass:[NSArray class]]) {
            if (!jsonError) {
                jsonError = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCannotParseResponse userInfo:nil];
            }
            completion(nil, jsonError);
            return;
        }
        
        completion(json, nil);
    }];
}

- (NSArray *)soundsFromArray:(NSArray *)soundsData authors:(NSArray *)authorsData {
    NSMutableDictionary *authorNames = [NSMutableDictionary dictionaryWithCapacity:[authorsData count]];
    for (NSDictionary *author in authorsData) {
        [authorNames setObject:[author objectForKey:@"name"] forKey:[author objectForKey:@"id"]];
    }
    
    NSMutableArray *sounds = [NSMutableArray arrayWithCapacity:[soundsData count]];
    for (NSDictionary *data in soundsData) {
        Sound *sound = [[Sound alloc] init];
        sound->id = [data objectForKey:@"id"];
        sound->title = [data objectForKey:@"title"];
        sound->authorId = [data objectForKey:@"authorId"];
        sound->authorName = [authorNames objectForKey:sound->authorId];
        sound->dateAdded = [data objectForKey:@"dateAdded"];
        sound->duration = [[data objectForKey:@"duration"] doubleValue];
        [sound prepareForSearchAndSorting];
        [sounds addObject:sound];
    }
    
    return [Sound sortSounds:sounds by:SoundSortOptionTitle];
}

@end
