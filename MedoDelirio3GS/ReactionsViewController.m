//
//  ReactionsViewController.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "ReactionsViewController.h"
#import "MD3APIClient.h"
#import "Reaction.h"
#import "ReactionArt.h"
#import "ReactionGridView.h"
#import "ReactionViewController.h"

@interface ReactionsViewController ()

@property (strong, nonatomic) NSArray *reactions;
@property (nonatomic, getter = isLoading) BOOL loading;

- (void)loadReactions;
- (void)showReactions;
- (UIButton *)buttonForReaction:(Reaction *)reaction atIndex:(NSUInteger)index image:(UIImage *)image;
- (void)loadPhotoForReaction:(Reaction *)reaction intoButton:(UIButton *)button;
- (UILabel *)editorialNote;
- (void)cardTapped:(UIButton *)sender;

@end

@implementation ReactionsViewController

@synthesize gridView = _gridView;
@synthesize spinner = _spinner;
@synthesize reactions = _reactions;
@synthesize loading = _loading;

#pragma mark - View lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.gridView.backgroundColor = [UIColor groupTableViewBackgroundColor];
    
    // iOS 5 can unload the view when memory is low and call this again later.
    if (self.reactions) {
        [self showReactions];
    }
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    self.gridView = nil;
    self.spinner = nil;
}

// Coming back to this tab also tries again after an error.
- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    if (!self.reactions && !self.loading) {
        [self loadReactions];
    }
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation
{
    return (interfaceOrientation != UIInterfaceOrientationPortraitUpsideDown);
}

#pragma mark - Loading

- (void)loadReactions
{
    self.loading = YES;
    [self.spinner startAnimating];
    
    [[MD3APIClient sharedClient] getReactions:^(NSArray *reactions, NSError *error) {
        self.loading = NO;
        
        if (error) {
            NSLog(@"Error fetching reactions: %@", error);
            [self.spinner stopAnimating];
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Não Foi Possível Carregar as Reações"
                                                            message:@"Verifique a sua conexão com a internet e tente novamente."
                                                           delegate:self
                                                  cancelButtonTitle:@"Cancelar"
                                                  otherButtonTitles:@"Tentar Novamente", nil];
            [alert show];
            return;
        }
        
        self.reactions = reactions;
        [self showReactions];
    }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex != alertView.cancelButtonIndex && !self.loading) {
        [self loadReactions];
    }
}

#pragma mark - Grid

// The cards show up at once with their titles, and the photos come in as they arrive.
- (void)showReactions
{
    NSArray *reactions = self.reactions;
    [self.spinner startAnimating];
    
    dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
        NSMutableArray *images = [NSMutableArray arrayWithCapacity:[reactions count]];
        for (Reaction *reaction in reactions) {
            [images addObject:[ReactionArt cardForReaction:reaction photo:nil]];
        }
        
        dispatch_async(dispatch_get_main_queue(), ^{
            [self.spinner stopAnimating];
            
            // The view was unloaded meanwhile. The next viewDidLoad does this again.
            if (!self.gridView) {
                return;
            }
            
            NSMutableArray *buttons = [NSMutableArray arrayWithCapacity:[reactions count]];
            for (NSUInteger i = 0; i < [reactions count]; i++) {
                [buttons addObject:[self buttonForReaction:[reactions objectAtIndex:i] atIndex:i image:[images objectAtIndex:i]]];
            }
            self.gridView.cards = buttons;
            self.gridView.footerLabel = [self editorialNote];
            
            for (NSUInteger i = 0; i < [reactions count]; i++) {
                [self loadPhotoForReaction:[reactions objectAtIndex:i] intoButton:[buttons objectAtIndex:i]];
            }
        });
    });
}

- (UIButton *)buttonForReaction:(Reaction *)reaction atIndex:(NSUInteger)index image:(UIImage *)image
{
    // Buttons darken their image by themselves when touched.
    UIButton *button = [UIButton buttonWithType:UIButtonTypeCustom];
    [button setImage:image forState:UIControlStateNormal];
    button.tag = index;
    button.accessibilityLabel = reaction.title;
    [button addTarget:self action:@selector(cardTapped:) forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)loadPhotoForReaction:(Reaction *)reaction intoButton:(UIButton *)button
{
    [[MD3APIClient sharedClient] getPhotoForReaction:reaction completion:^(UIImage *photo) {
        // Without the photo, the card stays as it is.
        if (!photo) {
            return;
        }
        
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
            UIImage *image = [ReactionArt cardForReaction:reaction photo:photo];
            dispatch_async(dispatch_get_main_queue(), ^{
                [button setImage:image forState:UIControlStateNormal];
            });
        });
    }];
}

- (UILabel *)editorialNote
{
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.text = @"As reações e os conteúdos que as compõem são escolhas editoriais do criador do app, não dos apresentadores nem de qualquer outra pessoa envolvida com o podcast.";
    label.numberOfLines = 0;
    label.textAlignment = UITextAlignmentCenter;
    label.font = [UIFont systemFontOfSize:13];
    label.textColor = [UIColor colorWithRed:0.3 green:0.34 blue:0.42 alpha:1];
    label.shadowColor = [UIColor whiteColor];
    label.shadowOffset = CGSizeMake(0, 1);
    label.backgroundColor = [UIColor clearColor];
    return label;
}

- (void)cardTapped:(UIButton *)sender
{
    Reaction *reaction = [self.reactions objectAtIndex:sender.tag];
    [self.navigationController pushViewController:[[ReactionViewController alloc] initWithReaction:reaction] animated:YES];
}

@end
