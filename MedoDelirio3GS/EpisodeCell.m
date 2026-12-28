//
//  EpisodeCell.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "EpisodeCell.h"
#import "Episode.h"
#import "EpisodePlayer.h"
#import "EpisodeStore.h"

static const CGFloat kMargin = 10;
static const CGFloat kDetailHeight = 18;

@interface EpisodeCell ()

@property (strong, nonatomic) UILabel *titleLabel;
@property (strong, nonatomic) UILabel *detailLabel;

- (NSString *)detailText;
- (UIView *)accessoryViewForState:(EpisodeState)state;

@end

@implementation EpisodeCell

@synthesize episode = _episode;
@synthesize titleLabel = _titleLabel;
@synthesize detailLabel = _detailLabel;

+ (CGFloat)height {
    return 68;
}

- (id)initWithReuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:UITableViewCellStyleDefault reuseIdentifier:reuseIdentifier];
    if (self) {
        _titleLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _titleLabel.font = [UIFont boldSystemFontOfSize:15];
        _titleLabel.numberOfLines = 2;
        _titleLabel.highlightedTextColor = [UIColor whiteColor];
        [self.contentView addSubview:_titleLabel];
        
        _detailLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _detailLabel.font = [UIFont systemFontOfSize:13];
        _detailLabel.textColor = [UIColor grayColor];
        _detailLabel.highlightedTextColor = [UIColor whiteColor];
        [self.contentView addSubview:_detailLabel];
        
        self.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    
    CGRect bounds = self.contentView.bounds;
    CGFloat width = bounds.size.width - 2 * kMargin;
    CGSize titleSize = [self.titleLabel sizeThatFits:CGSizeMake(width, CGFLOAT_MAX)];
    
    // Both labels together in the middle, whether the title has one line or two.
    CGFloat titleHeight = MIN(titleSize.height, bounds.size.height - kDetailHeight);
    CGFloat top = floorf((bounds.size.height - titleHeight - kDetailHeight) / 2);
    self.titleLabel.frame = CGRectMake(kMargin, top, width, titleHeight);
    self.detailLabel.frame = CGRectMake(kMargin, top + titleHeight, width, kDetailHeight);
}

- (void)setEpisode:(Episode *)episode {
    _episode = episode;
    self.titleLabel.text = episode.title;
    [self updateState];
    [self setNeedsLayout];
}

- (void)updateState {
    EpisodeState state = [[EpisodePlayer sharedPlayer] stateOfEpisode:self.episode];
    BOOL isCurrent = state != EpisodeStateStopped;
    BOOL isStarted = isCurrent || [[EpisodeStore sharedStore] progressOfEpisode:self.episode] > 0;
    BOOL isPlayed = [[EpisodeStore sharedStore] isEpisodePlayed:self.episode];
    
    if (isStarted) {
        self.titleLabel.textColor = [UIColor colorWithRed:0.16 green:0.36 blue:0.69 alpha:1];
    } else {
        self.titleLabel.textColor = isPlayed ? [UIColor grayColor] : [UIColor blackColor];
    }
    self.detailLabel.text = [self detailText];
    self.accessoryView = [self accessoryViewForState:state];
}

- (NSString *)detailText {
    EpisodePlayer *player = [EpisodePlayer sharedPlayer];
    BOOL isCurrent = [player stateOfEpisode:self.episode] != EpisodeStateStopped;
    NSTimeInterval duration = isCurrent ? player.duration : self.episode.duration;
    NSTimeInterval progress = isCurrent ? player.currentTime : [[EpisodeStore sharedStore] progressOfEpisode:self.episode];
    
    NSString *status = nil;
    if (progress > 0) {
        NSString *remaining = [Episode minutesTextForDuration:duration - progress];
        BOOL isOne = [remaining isEqualToString:@"1 min"] || [remaining isEqualToString:@"1 h"];
        status = [NSString stringWithFormat:(isOne ? @"falta %@" : @"faltam %@"), remaining];
    } else if ([[EpisodeStore sharedStore] isEpisodePlayed:self.episode]) {
        status = @"ouvido";
    } else {
        status = [Episode minutesTextForDuration:duration];
    }
    return [NSString stringWithFormat:@"%@, %@", [self.episode shortDateText], status];
}

// Nil brings back the arrow, which is the accessory type.
- (UIView *)accessoryViewForState:(EpisodeState)state {
    // It's called every second, and the spinner has to keep spinning.
    if (state == EpisodeStateLoading) {
        if ([self.accessoryView isKindOfClass:[UIActivityIndicatorView class]]) {
            return self.accessoryView;
        }
        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
        [spinner startAnimating];
        return spinner;
    }
    
    NSString *imageName = nil;
    if (state != EpisodeStateStopped) {
        imageName = @"speaker_icon.png";
    } else if ([[EpisodeStore sharedStore] progressOfEpisode:self.episode] == 0 && [[EpisodeStore sharedStore] isEpisodePlayed:self.episode]) {
        imageName = @"played_icon.png";
    }
    return imageName ? [[UIImageView alloc] initWithImage:[UIImage imageNamed:imageName]] : nil;
}

@end
