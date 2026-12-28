//
//  Application.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

// Hands the lock screen's buttons to SystemControls. iOS 5 sends them to the first responder,
// which here can be a search bar or nothing at all, so they are caught before that.
@interface Application : UIApplication

@end
