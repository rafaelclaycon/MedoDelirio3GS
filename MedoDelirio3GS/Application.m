//
//  Application.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "Application.h"
#import "SystemControls.h"

@implementation Application

- (void)sendEvent:(UIEvent *)event {
    if (event.type == UIEventTypeRemoteControl) {
        [[SystemControls sharedControls] handleRemoteControlEvent:event];
    } else {
        [super sendEvent:event];
    }
}

@end
