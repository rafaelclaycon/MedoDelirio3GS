//
//  Reaction.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <Foundation/Foundation.h>

@interface Reaction : NSObject

@property (copy, nonatomic) NSString *reactionId;
@property (copy, nonatomic) NSString *title;
@property (nonatomic) NSInteger position;
@property (copy, nonatomic) NSString *imageAddress;

// Who took the photo. Nil when there's nobody to credit.
@property (copy, nonatomic) NSString *photoCredit;

// From one of the server's reactions.
- (id)initWithDictionary:(NSDictionary *)dictionary;

@end
