//
//  MD3APIClient.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/6/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class Reaction;
@class Sound;

@interface MD3APIClient : NSObject

+ (MD3APIClient*)sharedClient;

// Gives an array of Sound, sorted by title, with the author names filled in. Only downloads them once.
// The completion block runs on the main thread.
- (void)getSounds:(void (^)(NSArray *sounds, NSError *error))completion;

// Gives the MP3 of a sound, downloading it only the first time.
// The error code is NSURLErrorFileDoesNotExist when the server doesn't have it.
// The completion block runs on the main thread.
- (void)getAudioForSound:(Sound *)sound completion:(void (^)(NSData *audio, NSError *error))completion;

// Gives an array of Reaction, in the order chosen on the server.
// The completion block runs on the main thread.
- (void)getReactions:(void (^)(NSArray *reactions, NSError *error))completion;

// Gives an array of Sound, in the order chosen on the server.
// The completion block runs on the main thread.
- (void)getSoundsForReaction:(Reaction *)reaction completion:(void (^)(NSArray *sounds, NSError *error))completion;

// Gives the photo of a reaction, as wide as the screen, downloading it only the first time.
// Gives nil when it can't be downloaded or iOS can't read it.
// The completion block runs on the main thread.
- (void)getPhotoForReaction:(Reaction *)reaction completion:(void (^)(UIImage *photo))completion;

@end
