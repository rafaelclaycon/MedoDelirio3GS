//
//  FirstViewController.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/31/24.
//  Copyright (c) 2024 __MyCompanyName__. All rights reserved.
//

#import "SoundListViewController.h"

@interface FirstViewController : SoundListViewController <UIAlertViewDelegate, UIActionSheetDelegate>

@property (weak, nonatomic) IBOutlet UISearchBar *searchBar;

- (IBAction)showSortOptions:(id)sender;

@end
