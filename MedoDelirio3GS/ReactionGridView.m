//
//  ReactionGridView.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "ReactionGridView.h"
#import "ReactionArt.h"

static const CGFloat kSpacing = 12;

@interface ReactionGridView ()

// The width the cards were last laid out for.
@property (nonatomic) CGFloat laidOutWidth;

@end

@implementation ReactionGridView

@synthesize cards = _cards;
@synthesize footerLabel = _footerLabel;
@synthesize laidOutWidth = _laidOutWidth;

- (void)setCards:(NSArray *)cards {
    [_cards makeObjectsPerformSelector:@selector(removeFromSuperview)];
    _cards = [cards copy];
    for (UIView *card in _cards) {
        [self addSubview:card];
    }
    self.laidOutWidth = 0;
    [self setNeedsLayout];
}

- (void)setFooterLabel:(UILabel *)footerLabel {
    [_footerLabel removeFromSuperview];
    _footerLabel = footerLabel;
    if (_footerLabel) {
        [self addSubview:_footerLabel];
    }
    self.laidOutWidth = 0;
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    
    // This also runs on every bit of scrolling, but only turning the iPhone moves the cards.
    CGFloat width = self.bounds.size.width;
    if (width == self.laidOutWidth) {
        return;
    }
    self.laidOutWidth = width;
    
    CGSize size = [ReactionArt cardSize];
    NSInteger columns = MAX(1, (NSInteger)floorf((width - kSpacing) / (size.width + kSpacing)));
    CGFloat margin = floorf((width - columns * size.width - (columns - 1) * kSpacing) / 2);
    
    CGFloat bottom = kSpacing;
    for (NSUInteger i = 0; i < [self.cards count]; i++) {
        CGFloat x = margin + (i % columns) * (size.width + kSpacing);
        CGFloat y = kSpacing + (i / columns) * (size.height + kSpacing);
        [[self.cards objectAtIndex:i] setFrame:CGRectMake(x, y, size.width, size.height)];
        bottom = y + size.height + kSpacing;
    }
    
    if (self.footerLabel) {
        CGFloat footerWidth = width - 2 * margin;
        CGFloat footerHeight = ceilf([self.footerLabel sizeThatFits:CGSizeMake(footerWidth, CGFLOAT_MAX)].height);
        self.footerLabel.frame = CGRectMake(margin, bottom, footerWidth, footerHeight);
        bottom += footerHeight + kSpacing;
    }
    
    self.contentSize = CGSizeMake(width, bottom);
}

@end
