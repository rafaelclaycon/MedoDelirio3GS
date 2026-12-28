//
//  EpisodeCell.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class Episode;

// The title in up to two lines, with the date and how much is left under it.
@interface EpisodeCell : UITableViewCell

+ (CGFloat)height;

- (id)initWithReuseIdentifier:(NSString *)reuseIdentifier;

@property (strong, nonatomic) Episode *episode;

// Follows the player.
- (void)updateState;

@end
