//
//  FirstViewController.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/31/24.
//  Copyright (c) 2024 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@interface FirstViewController : UIViewController <UITableViewDataSource, UIAlertViewDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;
@property (weak, nonatomic) IBOutlet UISearchBar *searchBar;

@end
