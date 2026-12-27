//
//  ReactionsViewController.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class ReactionGridView;

@interface ReactionsViewController : UIViewController <UIAlertViewDelegate>

@property (weak, nonatomic) IBOutlet ReactionGridView *gridView;
@property (weak, nonatomic) IBOutlet UIActivityIndicatorView *spinner;

@end
