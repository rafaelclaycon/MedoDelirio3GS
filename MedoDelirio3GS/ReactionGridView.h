//
//  ReactionGridView.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

// Lays out cards in as many columns as fit, and the footer below them.
// UICollectionView only arrived in iOS 6.
@interface ReactionGridView : UIScrollView

@property (copy, nonatomic) NSArray *cards;
@property (strong, nonatomic) UILabel *footerLabel;

@end
