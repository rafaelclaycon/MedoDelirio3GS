//
//  ReactionViewController.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "ReactionViewController.h"
#import "MD3APIClient.h"
#import "Reaction.h"
#import "ReactionArt.h"

static const CGFloat kHeaderHeight = 130;
static const CGFloat kCountHeight = 26;

@interface ReactionViewController ()

@property (strong, nonatomic) Reaction *reaction;

- (void)loadSounds;
- (void)showSounds;
- (UIView *)spinnerView;
- (UIView *)headerView;
- (UIView *)creditView;

@end

@implementation ReactionViewController

@synthesize reaction = _reaction;

- (id)initWithReaction:(Reaction *)reaction
{
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _reaction = reaction;
        self.title = reaction.title;
    }
    return self;
}

#pragma mark - View lifecycle

- (void)loadView
{
    UITableView *tableView = [[UITableView alloc] initWithFrame:CGRectMake(0, 0, 320, 367) style:UITableViewStylePlain];
    tableView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    tableView.dataSource = self;
    tableView.delegate = self;
    self.view = tableView;
    self.tableView = tableView;
}

- (void)viewDidLoad
{
    [super viewDidLoad];
    
    // iOS 5 can unload the view when memory is low and call this again later.
    if (self.visibleSounds) {
        [self showSounds];
    } else {
        self.tableView.tableFooterView = [self spinnerView];
        [self loadSounds];
    }
}

- (void)viewWillDisappear:(BOOL)animated
{
    [super viewWillDisappear:animated];
    
    // Going back to the grid, where there would be no way to stop the sound.
    if ([self isMovingFromParentViewController]) {
        [self stopPlaying];
    }
}

#pragma mark - Loading

- (void)loadSounds
{
    [[MD3APIClient sharedClient] getSoundsForReaction:self.reaction completion:^(NSArray *sounds, NSError *error) {
        // Already went back to the grid.
        if (!self.navigationController) {
            return;
        }
        
        if (error) {
            NSLog(@"Error fetching the sounds of a reaction: %@", error);
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Não Foi Possível Carregar a Reação"
                                                            message:@"Verifique a sua conexão com a internet e tente novamente."
                                                           delegate:self
                                                  cancelButtonTitle:@"Cancelar"
                                                  otherButtonTitles:@"Tentar Novamente", nil];
            [alert show];
            return;
        }
        
        self.visibleSounds = sounds;
        [self showSounds];
    }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex != alertView.cancelButtonIndex) {
        [self loadSounds];
    } else {
        [self.navigationController popViewControllerAnimated:YES];
    }
}

- (void)showSounds
{
    self.tableView.tableHeaderView = [self headerView];
    self.tableView.tableFooterView = [self creditView];
    [self.tableView reloadData];
}

#pragma mark - Subviews

- (UIView *)spinnerView
{
    UIView *view = [[UIView alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 88)];
    UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    spinner.center = CGPointMake(CGRectGetMidX(view.bounds), CGRectGetMidY(view.bounds));
    spinner.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin | UIViewAutoresizingFlexibleRightMargin;
    [spinner startAnimating];
    [view addSubview:spinner];
    return view;
}

- (UIView *)headerView
{
    CGRect frame = CGRectMake(0, 0, self.tableView.bounds.size.width, kHeaderHeight);
    UIImageView *photoView = [[UIImageView alloc] initWithFrame:frame];
    photoView.contentMode = UIViewContentModeScaleAspectFill;
    photoView.clipsToBounds = YES;
    photoView.image = [ReactionArt backgroundForReaction:self.reaction size:frame.size];
    [[MD3APIClient sharedClient] getPhotoForReaction:self.reaction completion:^(UIImage *photo) {
        if (photo) {
            photoView.image = photo;
        }
    }];
    
    NSUInteger count = [self.visibleSounds count];
    UILabel *countLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, kHeaderHeight - kCountHeight, frame.size.width, kCountHeight)];
    countLabel.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    countLabel.text = [NSString stringWithFormat:(count == 1 ? @"%lu item" : @"%lu itens"), (unsigned long)count];
    countLabel.textAlignment = UITextAlignmentCenter;
    countLabel.font = [UIFont boldSystemFontOfSize:13];
    countLabel.textColor = [UIColor whiteColor];
    countLabel.backgroundColor = [UIColor colorWithWhite:0 alpha:0.6];
    [photoView addSubview:countLabel];
    
    return photoView;
}

- (UIView *)creditView
{
    if (!self.reaction.photoCredit) {
        return nil;
    }
    
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 54)];
    label.text = [NSString stringWithFormat:@"Foto: %@", self.reaction.photoCredit];
    label.numberOfLines = 2;
    label.textAlignment = UITextAlignmentCenter;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor grayColor];
    return label;
}

@end
