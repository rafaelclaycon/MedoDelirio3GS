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

static NSString * const kSortOptionKey = @"soundSortOption";

// In the same order as the modern app's menu.
static const SoundSortOption kSortOptions[] = {
    SoundSortOptionMostRecentFirst,
    SoundSortOptionShortestFirst,
    SoundSortOptionTitle,
    SoundSortOptionAuthorName,
    SoundSortOptionLongestFirst
};
static const NSInteger kSortOptionCount = sizeof(kSortOptions) / sizeof(kSortOptions[0]);

@interface FirstViewController () <UISearchBarDelegate>

// All of them, already sorted. The ones in the table, visibleSounds, are only the ones that match the search.
@property (strong, nonatomic) NSArray *sounds;

- (void)loadSounds;
- (SoundSortOption)sortOption;
- (NSString *)titleForSortOption:(SoundSortOption)option;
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
        
        self.sounds = [Sound sortSounds:sounds by:[self sortOption]];
        [self updateVisibleSounds];
    }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex != alertView.cancelButtonIndex) {
        [self loadSounds];
    }
}

#pragma mark - Sorting

- (SoundSortOption)sortOption
{
    NSNumber *saved = [[NSUserDefaults standardUserDefaults] objectForKey:kSortOptionKey];
    return saved ? (SoundSortOption)[saved intValue] : SoundSortOptionMostRecentFirst;
}

- (NSString *)titleForSortOption:(SoundSortOption)option
{
    switch (option) {
        case SoundSortOptionTitle:
            return @"Título";
        case SoundSortOptionAuthorName:
            return @"Nome do Autor";
        case SoundSortOptionMostRecentFirst:
            return @"Mais Recentes no Topo";
        case SoundSortOptionShortestFirst:
            return @"Mais Curtas no Topo";
        case SoundSortOptionLongestFirst:
            return @"Mais Longas no Topo";
    }
    return nil;
}

- (IBAction)showSortOptions:(id)sender
{
    [self.searchBar resignFirstResponder];
    
    UIActionSheet *sheet = [[UIActionSheet alloc] initWithTitle:@"Ordenação" delegate:self cancelButtonTitle:nil destructiveButtonTitle:nil otherButtonTitles:nil];
    for (NSInteger i = 0; i < kSortOptionCount; i++) {
        NSString *title = [self titleForSortOption:kSortOptions[i]];
        BOOL isCurrent = (kSortOptions[i] == [self sortOption]);
        [sheet addButtonWithTitle:(isCurrent ? [@"✓ " stringByAppendingString:title] : title)];
    }
    
    // Added last so that it stays at the bottom.
    sheet.cancelButtonIndex = [sheet addButtonWithTitle:@"Cancelar"];
    
    // From the tab bar, because it would otherwise cover part of the Cancelar button.
    [sheet showFromTabBar:self.tabBarController.tabBar];
}

- (void)actionSheet:(UIActionSheet *)actionSheet clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex < 0 || buttonIndex >= kSortOptionCount) {
        return;
    }
    
    SoundSortOption option = kSortOptions[buttonIndex];
    [[NSUserDefaults standardUserDefaults] setObject:[NSNumber numberWithInt:option] forKey:kSortOptionKey];
    
    // From the order by title, so that ties always end up in it.
    self.sounds = [Sound sortSounds:[Sound sortSounds:self.sounds by:SoundSortOptionTitle] by:option];
    [self updateVisibleSounds];
    [self.tableView setContentOffset:CGPointZero animated:NO];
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
