//
//  EpisodesViewController.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "EpisodesViewController.h"
#import "Episode.h"
#import "EpisodeCell.h"
#import "EpisodePlayer.h"
#import "NowPlayingViewController.h"
#import "PodcastClient.h"
#import "Sound.h"

// New episodes don't come out more often than that.
static const NSTimeInterval kRefreshInterval = 60 * 60;

@interface EpisodesViewController ()

// From the newest to the oldest. Nil until they arrive.
@property (strong, nonatomic) NSArray *episodes;

// The ones in the table, which match the search, in one array for each year.
@property (strong, nonatomic) NSArray *visibleYears;

@property (nonatomic, getter = isLoading) BOOL loading;
@property (strong, nonatomic) NSDate *lastDownload;

- (void)loadIfNeeded;
- (void)loadEpisodes;
- (void)downloadEpisodes;
- (void)showEpisodes:(NSArray *)episodes;
- (void)updateVisibleYears;
- (UIView *)noResultsView;
- (void)playerDidChange;
- (void)playerDidAdvance;
- (void)updateVisibleCells;
- (void)updateNowPlayingButton;
- (void)showNowPlaying;
- (Episode *)episodeAtIndexPath:(NSIndexPath *)indexPath;

@end

@implementation EpisodesViewController

@synthesize tableView = _tableView;
@synthesize searchBar = _searchBar;
@synthesize spinner = _spinner;
@synthesize episodes = _episodes;
@synthesize visibleYears = _visibleYears;
@synthesize loading = _loading;
@synthesize lastDownload = _lastDownload;

#pragma mark - View lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];
    self.tableView.rowHeight = [EpisodeCell height];
    [self updateNowPlayingButton];
    
    NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
    [center addObserver:self selector:@selector(playerDidChange) name:EpisodePlayerDidChangeNotification object:nil];
    [center addObserver:self selector:@selector(playerDidAdvance) name:EpisodePlayerDidAdvanceNotification object:nil];
    [center addObserver:self selector:@selector(loadIfNeeded) name:UIApplicationWillEnterForegroundNotification object:nil];
    
    // iOS 5 can unload the view when memory is low and call this again later.
    if (self.episodes) {
        [self updateVisibleYears];
    }
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    self.tableView = nil;
    self.searchBar = nil;
    self.spinner = nil;
}

// Coming back to this tab also tries again after an error.
- (void)viewWillAppear:(BOOL)animated
{
    [super viewWillAppear:animated];
    
    NSIndexPath *selected = [self.tableView indexPathForSelectedRow];
    if (selected) {
        [self.tableView deselectRowAtIndexPath:selected animated:animated];
    }
    [self loadIfNeeded];
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation
{
    return (interfaceOrientation != UIInterfaceOrientationPortraitUpsideDown);
}

#pragma mark - Loading

- (void)loadIfNeeded
{
    if (!self.lastDownload || -[self.lastDownload timeIntervalSinceNow] > kRefreshInterval) {
        [self loadEpisodes];
    }
}

// Shows the list from the last time while the new one downloads.
- (void)loadEpisodes
{
    if (self.loading) {
        return;
    }
    self.loading = YES;
    
    if (self.episodes) {
        [self downloadEpisodes];
        return;
    }
    
    [self.spinner startAnimating];
    [[PodcastClient sharedClient] getSavedEpisodes:^(NSArray *episodes) {
        if (episodes) {
            [self showEpisodes:episodes];
        }
        [self downloadEpisodes];
    }];
}

- (void)downloadEpisodes
{
    [UIApplication sharedApplication].networkActivityIndicatorVisible = YES;
    
    [[PodcastClient sharedClient] downloadEpisodes:^(NSArray *episodes, NSError *error) {
        [UIApplication sharedApplication].networkActivityIndicatorVisible = NO;
        self.loading = NO;
        
        if (episodes) {
            self.lastDownload = [NSDate date];
            [self showEpisodes:episodes];
            return;
        }
        
        NSLog(@"Error fetching episodes: %@", error);
        [self.spinner stopAnimating];
        
        // Otherwise, the list from the last time is good enough.
        if (!self.episodes) {
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Não Foi Possível Carregar os Episódios"
                                                            message:@"Verifique a sua conexão com a internet e tente novamente."
                                                           delegate:self
                                                  cancelButtonTitle:@"Cancelar"
                                                  otherButtonTitles:@"Tentar Novamente", nil];
            [alert show];
        }
    }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex != alertView.cancelButtonIndex) {
        [self loadEpisodes];
    }
}

- (void)showEpisodes:(NSArray *)episodes
{
    [self.spinner stopAnimating];
    self.episodes = episodes;
    [self updateVisibleYears];
}

#pragma mark - Search

- (void)updateVisibleYears
{
    NSArray *episodes = self.episodes;
    NSArray *words = [Sound searchWordsFromText:self.searchBar.text];
    if ([words count] > 0) {
        episodes = [episodes filteredArrayUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(Episode *episode, NSDictionary *bindings) {
            return [episode matchesSearchWords:words];
        }]];
    }
    self.visibleYears = [Episode groupEpisodesByYear:episodes];
    [self.tableView reloadData];
    
    // The list may still be downloading, and that isn't the same as finding nothing.
    BOOL foundNothing = self.episodes && [episodes count] == 0;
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
    [self updateVisibleYears];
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
    [self updateVisibleYears];
}

// The keyboard covers the end of the list, so scrolling puts it away.
- (void)scrollViewWillBeginDragging:(UIScrollView *)scrollView
{
    [self.searchBar resignFirstResponder];
}

#pragma mark - Player

- (void)playerDidChange
{
    [self updateNowPlayingButton];
    [self updateVisibleCells];
}

- (void)playerDidAdvance
{
    [self updateVisibleCells];
}

- (void)updateVisibleCells
{
    for (EpisodeCell *cell in [self.tableView visibleCells]) {
        [cell updateState];
    }
}

// Only there while there is something to go back to, like in the Music app.
- (void)updateNowPlayingButton
{
    BOOL isNeeded = [EpisodePlayer sharedPlayer].currentEpisode != nil;
    if (!isNeeded) {
        self.navigationItem.rightBarButtonItem = nil;
    } else if (!self.navigationItem.rightBarButtonItem) {
        self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Tocando"
                                                                                  style:UIBarButtonItemStyleBordered
                                                                                 target:self
                                                                                 action:@selector(showNowPlaying)];
    }
}

- (void)showNowPlaying
{
    // Two quick taps would push it twice.
    if (self.navigationController.topViewController == self) {
        [self.searchBar resignFirstResponder];
        [self.navigationController pushViewController:[[NowPlayingViewController alloc] init] animated:YES];
    }
}

#pragma mark - Table view

- (Episode *)episodeAtIndexPath:(NSIndexPath *)indexPath
{
    return [[self.visibleYears objectAtIndex:indexPath.section] objectAtIndex:indexPath.row];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView
{
    return [self.visibleYears count];
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section
{
    Episode *episode = [[self.visibleYears objectAtIndex:section] objectAtIndex:0];
    return [NSString stringWithFormat:@"%ld", (long)episode.year];
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return [[self.visibleYears objectAtIndex:section] count];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    static NSString *cellIdentifier = @"EpisodeCell";
    
    EpisodeCell *cell = [tableView dequeueReusableCellWithIdentifier:cellIdentifier];
    if (!cell) {
        cell = [[EpisodeCell alloc] initWithReuseIdentifier:cellIdentifier];
    }
    cell.episode = [self episodeAtIndexPath:indexPath];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [[EpisodePlayer sharedPlayer] openEpisode:[self episodeAtIndexPath:indexPath]];
    
    // The current one may have been paused.
    [[EpisodePlayer sharedPlayer] play];
    [self showNowPlaying];
}

@end
