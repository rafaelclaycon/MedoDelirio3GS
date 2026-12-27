//
//  MD3APIClient.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/6/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import "MD3APIClient.h"
#import "Sound.h"

// Plain HTTP on purpose: the server's HTTPS doesn't accept the TLS versions iOS 5 uses by default.
static NSString * const kBaseURL = @"http://medodelirioios.com:8080/";

@interface MD3APIClient ()

// Answers are parsed here, off the main thread, so the app doesn't freeze on an older iPhone.
@property (strong, nonatomic) NSOperationQueue *queue;

- (void)getDataAtPath:(NSString *)path completion:(void (^)(NSData *data, NSError *error))completion;
- (void)getArrayAtPath:(NSString *)path completion:(void (^)(NSArray *array, NSError *error))completion;
- (NSString *)cachedAudioPathForSound:(Sound *)sound;
- (NSArray *)soundsFromArray:(NSArray *)soundsData authors:(NSArray *)authorsData;

@end

@implementation MD3APIClient

@synthesize queue = _queue;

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
    }
    return self;
}

- (void)getSounds:(void (^)(NSArray *, NSError *))completion {
    void (^finish)(NSArray *, NSError *) = ^(NSArray *sounds, NSError *error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) {
                completion(sounds, error);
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

#pragma mark - Private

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
        [sound prepareForSearch];
        [sounds addObject:sound];
    }
    
    [sounds sortUsingComparator:^NSComparisonResult(Sound *a, Sound *b) {
        return [a->title localizedStandardCompare:b->title];
    }];
    return sounds;
}

@end
