//
//  NowPlayingViewController.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "NowPlayingViewController.h"
#import "Episode.h"
#import "EpisodePlayer.h"
#import "PodcastClient.h"

static const CGFloat kTitleHeight = 62;
static const CGFloat kSliderHeight = 34;
static const CGFloat kControlsHeight = 72;
static const CGFloat kTimeWidth = 56;

@interface NowPlayingViewController ()

@property (strong, nonatomic) UILabel *titleLabel;
@property (strong, nonatomic) UILabel *dateLabel;
@property (strong, nonatomic) UILabel *elapsedLabel;
@property (strong, nonatomic) UILabel *remainingLabel;
@property (strong, nonatomic) UISlider *slider;
@property (strong, nonatomic) UIImageView *coverView;
@property (strong, nonatomic) UIButton *skipBackButton;
@property (strong, nonatomic) UIButton *playButton;
@property (strong, nonatomic) UIButton *skipForwardButton;
@property (strong, nonatomic) UIActivityIndicatorView *spinner;

// The one on the screen. The player can stop before the screen goes away.
@property (strong, nonatomic) Episode *episode;

- (UILabel *)labelWithFont:(UIFont *)font color:(UIColor *)color;
- (UIButton *)buttonWithImageNamed:(NSString *)imageName label:(NSString *)label action:(SEL)action;
- (void)showEpisode;
- (void)playerDidChange;
- (void)update;
- (void)showTime:(NSTimeInterval)time;
- (void)sliderDidMove;
- (void)sliderWasReleased;
- (void)skipBack;
- (void)togglePlayPause;
- (void)skipForward;
- (void)showSpeeds;

@end

@implementation NowPlayingViewController

@synthesize titleLabel = _titleLabel;
@synthesize dateLabel = _dateLabel;
@synthesize elapsedLabel = _elapsedLabel;
@synthesize remainingLabel = _remainingLabel;
@synthesize slider = _slider;
@synthesize coverView = _coverView;
@synthesize skipBackButton = _skipBackButton;
@synthesize playButton = _playButton;
@synthesize skipForwardButton = _skipForwardButton;
@synthesize spinner = _spinner;
@synthesize episode = _episode;

- (id)init
{
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        self.hidesBottomBarWhenPushed = YES;
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"1x"
                                                                                  style:UIBarButtonItemStyleBordered
                                                                                 target:self
                                                                                 action:@selector(showSpeeds)];
    }
    return self;
}

- (void)dealloc
{
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

#pragma mark - View lifecycle

- (void)loadView
{
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 320, 416)];
    view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    view.backgroundColor = [UIColor blackColor];
    self.view = view;
    
    self.titleLabel = [self labelWithFont:[UIFont boldSystemFontOfSize:14] color:[UIColor whiteColor]];
    self.titleLabel.numberOfLines = 2;
    self.dateLabel = [self labelWithFont:[UIFont systemFontOfSize:12] color:[UIColor lightGrayColor]];
    self.elapsedLabel = [self labelWithFont:[UIFont boldSystemFontOfSize:12] color:[UIColor lightGrayColor]];
    self.remainingLabel = [self labelWithFont:[UIFont boldSystemFontOfSize:12] color:[UIColor lightGrayColor]];
    
    self.slider = [[UISlider alloc] initWithFrame:CGRectZero];
    self.slider.accessibilityLabel = @"Posição";
    [self.slider addTarget:self action:@selector(sliderDidMove) forControlEvents:UIControlEventValueChanged];
    [self.slider addTarget:self action:@selector(sliderWasReleased) forControlEvents:(UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel)];
    [view addSubview:self.slider];
    
    self.coverView = [[UIImageView alloc] initWithFrame:CGRectZero];
    self.coverView.contentMode = UIViewContentModeScaleAspectFill;
    self.coverView.clipsToBounds = YES;
    self.coverView.backgroundColor = [UIColor colorWithWhite:0.12 alpha:1];
    [view addSubview:self.coverView];
    
    self.skipBackButton = [self buttonWithImageNamed:@"skip_back.png" label:@"Voltar 15 segundos" action:@selector(skipBack)];
    self.playButton = [self buttonWithImageNamed:nil label:nil action:@selector(togglePlayPause)];
    self.skipForwardButton = [self buttonWithImageNamed:@"skip_forward.png" label:@"Avançar 30 segundos" action:@selector(skipForward)];
    
    self.spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleWhiteLarge];
    [view addSubview:self.spinner];
}

- (UILabel *)labelWithFont:(UIFont *)font color:(UIColor *)color
{
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.font = font;
    label.textColor = color;
    label.textAlignment = UITextAlignmentCenter;
    label.backgroundColor = [UIColor clearColor];
    [self.view addSubview:label];
    return label;
}

- (UIButton *)buttonWithImageNamed:(NSString *)imageName label:(NSString *)label action:(SEL)action
{
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    button.accessibilityLabel = label;
    button.showsTouchWhenHighlighted = YES;
    if (imageName) {
        [button setImage:[UIImage imageNamed:imageName] forState:UIControlStateNormal];
    }
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:button];
    return button;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    [self showEpisode];
    [self update];
    
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(playerDidChange) name:EpisodePlayerDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(update) name:EpisodePlayerDidAdvanceNotification object:nil];
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    self.navigationController.navigationBar.barStyle = UIBarStyleBlack;
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleBlackOpaque animated:animated];
}

- (void)viewWillDisappear:(BOOL)animated
{
    [super viewWillDisappear:animated];
    self.navigationController.navigationBar.barStyle = UIBarStyleDefault;
    [[UIApplication sharedApplication] setStatusBarStyle:UIStatusBarStyleDefault animated:animated];
}

// The cover is a square as large as it can be in the room that the rest leaves, which on the 3GS is less
// than the width of the screen.
- (void)viewDidLayoutSubviews
{
    [super viewDidLayoutSubviews];
    
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    self.titleLabel.frame = CGRectMake(10, 5, width - 20, 36);
    self.dateLabel.frame = CGRectMake(10, 41, width - 20, 16);
    
    self.elapsedLabel.frame = CGRectMake(0, kTitleHeight, kTimeWidth, kSliderHeight - 8);
    self.remainingLabel.frame = CGRectMake(width - kTimeWidth, kTitleHeight, kTimeWidth, kSliderHeight - 8);
    self.slider.frame = CGRectMake(kTimeWidth, kTitleHeight + 1, width - 2 * kTimeWidth, 23);
    
    CGFloat coverTop = kTitleHeight + kSliderHeight;
    CGFloat coverRoom = height - coverTop - kControlsHeight;
    CGFloat side = MIN(width, coverRoom);
    self.coverView.frame = CGRectMake(floorf((width - side) / 2), coverTop + floorf((coverRoom - side) / 2), side, side);
    
    CGFloat controlsTop = height - kControlsHeight;
    CGFloat buttonWidth = 80;
    self.skipBackButton.frame = CGRectMake(20, controlsTop, buttonWidth, kControlsHeight);
    self.playButton.frame = CGRectMake((width - buttonWidth) / 2, controlsTop, buttonWidth, kControlsHeight);
    self.skipForwardButton.frame = CGRectMake(width - 20 - buttonWidth, controlsTop, buttonWidth, kControlsHeight);
    self.spinner.center = self.playButton.center;
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation
{
    return (interfaceOrientation == UIInterfaceOrientationPortrait);
}

#pragma mark - Player

- (void)showEpisode
{
    self.episode = [EpisodePlayer sharedPlayer].currentEpisode;
    self.titleLabel.text = self.episode.title;
    self.dateLabel.text = [self.episode longDateText];
    
    [[PodcastClient sharedClient] getCoverForEpisode:self.episode completion:^(UIImage *cover) {
        self.coverView.image = cover;
    }];
}

- (void)playerDidChange
{
    // The episode ended.
    if (![EpisodePlayer sharedPlayer].currentEpisode) {
        if (self.navigationController.topViewController == self) {
            [self.navigationController popViewControllerAnimated:YES];
        }
        return;
    }
    [self update];
}

- (void)update
{
    EpisodePlayer *player = [EpisodePlayer sharedPlayer];
    self.navigationItem.rightBarButtonItem.title = [EpisodePlayer textForSpeed:player.speed];
    
    BOOL isLoading = player.state == EpisodeStateLoading;
    BOOL isPaused = player.state == EpisodeStatePaused;
    if (isLoading) {
        [self.playButton setImage:nil forState:UIControlStateNormal];
        [self.spinner startAnimating];
    } else {
        [self.playButton setImage:[UIImage imageNamed:(isPaused ? @"play.png" : @"pause.png")] forState:UIControlStateNormal];
        [self.spinner stopAnimating];
    }
    self.playButton.accessibilityLabel = isPaused ? @"Tocar" : @"Pausar";
    
    // While it's being moved, the finger is in charge.
    if (self.slider.tracking) {
        return;
    }
    self.slider.maximumValue = MAX(1, player.duration);
    self.slider.value = player.currentTime;
    [self showTime:player.currentTime];
}

- (void)showTime:(NSTimeInterval)time
{
    NSTimeInterval remaining = [EpisodePlayer sharedPlayer].duration - time;
    self.elapsedLabel.text = [Episode clockTextForTime:time];
    self.remainingLabel.text = [@"-" stringByAppendingString:[Episode clockTextForTime:remaining]];
    self.slider.accessibilityValue = self.elapsedLabel.text;
}

#pragma mark - Actions

- (void)sliderDidMove
{
    [self showTime:self.slider.value];
    
    // VoiceOver moves it without a finger to be released.
    if (!self.slider.tracking) {
        [self sliderWasReleased];
    }
}

- (void)sliderWasReleased
{
    [[EpisodePlayer sharedPlayer] seekToTime:self.slider.value];
}

- (void)skipBack
{
    [[EpisodePlayer sharedPlayer] skipSeconds:-15];
}

- (void)togglePlayPause
{
    [[EpisodePlayer sharedPlayer] togglePlayPause];
}

- (void)skipForward
{
    [[EpisodePlayer sharedPlayer] skipSeconds:30];
}

- (void)showSpeeds
{
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Velocidade" delegate:self cancelButtonTitle:nil destructiveButtonTitle:nil otherButtonTitles:nil];
    sheet.actionSheetStyle = UIActionSheetStyleBlackTranslucent;
    for (NSNumber *speed in [EpisodePlayer speeds]) {
        NSString *title = [EpisodePlayer textForSpeed:[speed floatValue]];
        BOOL isCurrent = [speed floatValue] == [EpisodePlayer sharedPlayer].speed;
        [sheet addButtonWithTitle:(isCurrent ? [@"✓ " stringByAppendingString:title] : title)];
    }
    
    // Added last so that it stays at the bottom.
    sheet.cancelButtonIndex = [sheet addButtonWithTitle:@"Cancelar"];
    [sheet showInView:self.view];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex
{
    NSArray *speeds = [EpisodePlayer speeds];
    if (buttonIndex >= 0 && buttonIndex < (NSInteger)[speeds count]) {
        [EpisodePlayer sharedPlayer].speed = [[speeds objectAtIndex:buttonIndex] floatValue];
    }
}

@end
