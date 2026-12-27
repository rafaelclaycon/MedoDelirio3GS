//
//  MD3APIClient.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 1/6/25.
//  Copyright (c) 2025 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

@interface MD3APIClient : NSObject

+ (MD3APIClient*)sharedClient;

// Gives an array of Sound, sorted by title, with the author names filled in.
// The completion block runs on the main thread.
- (void)getSounds:(void (^)(NSArray *sounds, NSError *error))completion;

@end
