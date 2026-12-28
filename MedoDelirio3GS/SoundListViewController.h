//
//  SoundListViewController.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

// A list of sounds that play when tapped. The Vírgulas tab and each reaction are built on it.
@interface SoundListViewController : UIViewController <UITableViewDataSource, UITableViewDelegate>

@property (weak, nonatomic) IBOutlet UITableView *tableView;

// The ones in the table. Setting it doesn't reload the table.
@property (strong, nonatomic) NSArray *visibleSounds;

- (void)stopPlaying;

// For when something else is about to play.
+ (void)stopPlayingAnyList;

@end
