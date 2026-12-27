//
//  FirstViewController.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/31/24.
//  Copyright (c) 2024 __MyCompanyName__. All rights reserved.
//

#import "FirstViewController.h"
#import "MD3APIClient.h"
#import "Sound.h"

@interface FirstViewController () <UISearchBarDelegate>

// All of them. The ones in the table, visibleSounds, are only the ones that match the search.
@property (strong, nonatomic) NSArray *sounds;

- (void)loadSounds;
- (void)updateVisibleSounds;
- (UIView *)noResultsView;

@end

@implementation FirstViewController

@synthesize searchBar = _searchBar;
@synthesize sounds = _sounds;

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Release any cached data, images, etc that aren't in use.
}

#pragma mark - View lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];
    
    // iOS 5 can unload the view when memory is low and call this again later.
    if (self.sounds) {
        [self updateVisibleSounds];
    } else {
        [self loadSounds];
    }
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    self.searchBar = nil;
}

- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
}

- (void)viewDidAppear:(BOOL)animated
{
    [super viewDidAppear:animated];
}

- (void)viewWillDisappear:(BOOL)animated
{
	[super viewWillDisappear:animated];
}

- (void)viewDidDisappear:(BOOL)animated
{
	[super viewDidDisappear:animated];
}

#pragma mark - Loading

- (void)loadSounds
{
    [UIApplication sharedApplication].networkActivityIndicatorVisible = YES;
    
    [[MD3APIClient sharedClient] getSounds:^(NSArray *sounds, NSError *error) {
        [UIApplication sharedApplication].networkActivityIndicatorVisible = NO;
        
        if (error) {
            NSLog(@"Error fetching sounds: %@", error);
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Não Foi Possível Carregar os Sons"
                                                            message:@"Verifique a sua conexão com a internet e tente novamente."
                                                           delegate:self
                                                  cancelButtonTitle:@"Cancelar"
                                                  otherButtonTitles:@"Tentar Novamente", nil];
            [alert show];
            return;
        }
        
        self.sounds = sounds;
        [self updateVisibleSounds];
    }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex != alertView.cancelButtonIndex) {
        [self loadSounds];
    }
}

#pragma mark - Search

- (void)updateVisibleSounds
{
    NSArray *words = [Sound searchWordsFromText:self.searchBar.text];
    if ([words count] == 0) {
        self.visibleSounds = self.sounds;
    } else {
        self.visibleSounds = [self.sounds filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(Sound *sound, NSDictionary *bindings) {
            return [sound matchesSearchWords:words];
        }]];
    }
    
    [self.tableView reloadData];
    
    // The list may still be downloading, and that isn't the same as finding nothing.
    BOOL foundNothing = self.sounds && [self.visibleSounds count] == 0;
    self.tableView.tableFooterView = foundNothing ? [self noResultsView] : nil;
}

- (UIView *)noResultsView
{
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, self.tableView.bounds.size.width, 88)];
    label.text = @"Nenhum Resultado";
    label.textAlignment = UITextAlignmentCenter;
    label.textColor = [UIColor grayColor];
    label.font = [UIFont boldSystemFontOfSize:20];
    return label;
}

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText
{
    [self updateVisibleSounds];
}

- (void)searchBarTextDidBeginEditing:(UISearchBar *)searchBar
{
    [searchBar setShowsCancelButton:YES animated:YES];
}

- (void)searchBarTextDidEndEditing:(UISearchBar *)searchBar
{
    [searchBar setShowsCancelButton:NO animated:YES];
}

- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar
{
    [searchBar resignFirstResponder];
}

- (void)searchBarCancelButtonClicked:(UISearchBar *)searchBar
{
    searchBar.text = @"";
    [searchBar resignFirstResponder];
    [self updateVisibleSounds];
}

// The keyboard covers the end of the list, so scrolling puts it away.
- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView
{
    [self.searchBar resignFirstResponder];
}

@end
