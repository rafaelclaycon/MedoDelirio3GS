//
//  PodcastClient.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "PodcastClient.h"
#import "Episode.h"
#import "FeedParser.h"
#import "ReactionArt.h"

// The same feed as the modern app's. It's only available through HTTPS, with TLS 1.2, and iOS 5 was
// the first one to have it. Its certificate comes from Starfield, which iOS 5 trusts.
static NSString * const kFeedAddress = @"https://www.spreaker.com/show/4711842/episodes/feed";

@interface PodcastClient ()

// Almost every episode has the same cover, so the last one stays in memory. Only used on the main thread.
@property (strong, nonatomic) NSURL *lastCoverURL;
@property (strong, nonatomic) UIImage *lastCover;

- (void)forgetCover;

+ (NSString *)pathForFile:(NSString *)fileName;
+ (void)saveData:(NSData *)data toFile:(NSString *)path;
+ (NSData *)downloadURL:(NSURL *)url error:(NSError **)error;

@end

@implementation PodcastClient

@synthesize lastCoverURL = _lastCoverURL;
@synthesize lastCover = _lastCover;

+ (PodcastClient *)sharedClient {
    static PodcastClient *sharedClient = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedClient = [[self alloc] init];
    });
    return sharedClient;
}

- (id)init {
    self = [super init];
    if (self) {
        [[NSNotificationCenter defaultCenter] addObserver:self
                                                 selector:@selector(forgetCover)
                                                     name:UIApplicationDidReceiveMemoryWarningNotification
                                                   object:nil];
    }
    return self;
}

#pragma mark - Episodes

- (void)getSavedEpisodes:(void (^)(NSArray *))completion {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSArray *episodes = [FeedParser episodesFromData:[NSData dataWithContentsOfFile:[PodcastClient pathForFile:@"feed.xml"]]];
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(episodes);
        });
    });
}

- (void)downloadEpisodes:(void (^)(NSArray *, NSError *))completion {
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSError *error = nil;
        NSArray *episodes = nil;
        NSData *data = [PodcastClient downloadURL:[NSURL URLWithString:kFeedAddress] error:&error];
        if (data) {
            episodes = [FeedParser episodesFromData:data];
            if (episodes) {
                [PodcastClient saveData:data toFile:[PodcastClient pathForFile:@"feed.xml"]];
            } else {
                error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCannotParseResponse userInfo:nil];
            }
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            completion(episodes, error);
        });
    });
}

#pragma mark - Covers

- (void)getCoverForEpisode:(Episode *)episode completion:(void (^)(UIImage *))completion {
    NSURL *url = episode.coverURL;
    if (!url || (self.lastCover && [url isEqual:self.lastCoverURL])) {
        completion(url ? self.lastCover : nil);
        return;
    }
    
    CGFloat pixelWidth = 320 * [UIScreen mainScreen].scale;
    NSString *path = [PodcastClient pathForFile:[url lastPathComponent]];
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        UIImage *cover = [UIImage imageWithContentsOfFile:path];
        if (!cover) {
            NSError *error = nil;
            NSData *data = [PodcastClient downloadURL:url error:&error];
            cover = data ? [ReactionArt photoWithData:data pixelWidth:pixelWidth] : nil;
            if (cover) {
                [PodcastClient saveData:UIImageJPEGRepresentation(cover, 0.8) toFile:path];
            } else {
                NSLog(@"No cover for %@: %@", episode.title, error);
            }
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            if (cover) {
                self.lastCoverURL = url;
                self.lastCover = cover;
            }
            completion(cover);
        });
    });
}

- (void)forgetCover {
    self.lastCover = nil;
}

#pragma mark - Private

// In Caches, so iOS can clear the files when it needs the space.
+ (NSString *)pathForFile:(NSString *)fileName {
    NSString *caches = [NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES) objectAtIndex:0];
    return [[caches stringByAppendingPathComponent:@"Podcast"] stringByAppendingPathComponent:fileName];
}

+ (void)saveData:(NSData *)data toFile:(NSString *)path {
    [[NSFileManager defaultManager] createDirectoryAtPath:[path stringByDeletingLastPathComponent]
                              withIntermediateDirectories:YES
                                               attributes:nil
                                                    error:NULL];
    [data writeToFile:path atomically:YES];
}

// Takes as long as the download, so it's only for other threads.
+ (NSData *)downloadURL:(NSURL *)url error:(NSError **)error {
    NSURLRequest *request = [NSURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30];
    NSURLResponse *response = nil;
    NSData *data = [NSURLConnection sendSynchronousRequest:request returningResponse:&response error:error];
    if (data && [(NSHTTPURLResponse *)response statusCode] != 200) {
        if (error) {
            *error = [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorBadServerResponse userInfo:nil];
        }
        return nil;
    }
    return data;
}

@end
