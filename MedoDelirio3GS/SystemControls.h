//
//  SystemControls.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

// Connects the episode player to the rest of the iPhone: lock screen, headphones and phone calls.
@interface SystemControls : NSObject

+ (SystemControls *)sharedControls;

- (void)start;

// For the buttons on the lock screen, in the multitasking bar and on the headphones.
- (void)handleRemoteControlEvent:(UIEvent *)event;

@end
