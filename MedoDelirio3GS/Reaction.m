//
//  Reaction.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "Reaction.h"

@implementation Reaction

@synthesize reactionId = _reactionId;
@synthesize title = _title;
@synthesize position = _position;
@synthesize imageAddress = _imageAddress;
@synthesize photoCredit = _photoCredit;

- (id)initWithDictionary:(NSDictionary *)dictionary {
    self = [super init];
    if (self) {
        _reactionId = [[dictionary objectForKey:@"id"] copy];
        _title = [[dictionary objectForKey:@"title"] copy];
        _position = [[dictionary objectForKey:@"position"] integerValue];
        _imageAddress = [[dictionary objectForKey:@"image"] copy];
        
        // Can be missing, null or empty.
        id credit = [dictionary objectForKey:@"attributionText"];
        if ([credit isKindOfClass:[NSString class]] && [credit length] > 0) {
            _photoCredit = [credit copy];
        }
    }
    return self;
}

@end
