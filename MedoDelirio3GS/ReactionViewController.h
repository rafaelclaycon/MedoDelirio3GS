//
//  ReactionViewController.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "SoundListViewController.h"

@class Reaction;

// The sounds of one reaction, with its photo on top.
@interface ReactionViewController : SoundListViewController <UIAlertViewDelegate>

- (id)initWithReaction:(Reaction *)reaction;

@end
