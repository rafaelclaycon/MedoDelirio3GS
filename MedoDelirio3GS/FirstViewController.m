//
//  FirstViewController.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/31/24.
//  Copyright (c) 2024 __MyCompanyName__. All rights reserved.
//

#import "FirstViewController.h"
#import <AVFoundation/AVFoundation.h>
#import "MD3APIClient.h"
#import "Sound.h"

@interface FirstViewController () <UITableViewDelegate, UISearchBarDelegate, AVAudioPlayerDelegate>

@property (strong, nonatomic) NSArray *sounds;

// The ones in the table: all of them, or only the ones that match the search.
@property (strong, nonatomic) NSArray *visibleSounds;

// The sound that was tapped. While its audio is still downloading, player is nil.
@property (strong, nonatomic) Sound *currentSound;
@property (strong, nonatomic) AVAudioPlayer *player;

- (void)loadSounds;
- (void)updateVisibleSounds;
- (UIView *)noResultsView;
- (void)playSound:(Sound *)sound;
- (void)stopPlaying;
- (void)showPlaybackError:(NSError *)error;
- (void)updateCellForSound:(Sound *)sound;
- (void)updateAccessoryOfCell:(UITableViewCell *)cell forSound:(Sound *)sound;

@end

@implementation FirstViewController

@synthesize tableView = _tableView;
@synthesize searchBar = _searchBar;
@synthesize sounds = _sounds;
@synthesize visibleSounds = _visibleSounds;
@synthesize currentSound = _currentSound;
@synthesize player = _player;

- (void)didReceiveMemoryWarning
{
    [super didReceiveMemoryWarning];
    // Release any cached data, images, etc that aren't in use.
}

#pragma mark - View lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];
    
    // Vírgulas play even with the iPhone on silent.
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:NULL];
    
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
    self.tableView = nil;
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

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation
{
    // Return YES for supported orientations
    return (interfaceOrientation != UIInterfaceOrientationPortraitUpsideDown);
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

#pragma mark - Playback

- (void)playSound:(Sound *)sound
{
    [self stopPlaying];
    self.currentSound = sound;
    [self updateCellForSound:sound];
    
    [[MD3APIClient sharedClient] getAudioForSound:sound completion:^(NSData *audio, NSError *error) {
        // Stopped, or another one was tapped, while this one was downloading.
        if (self.currentSound != sound || self.player) {
            return;
        }
        
        if (audio) {
            self.player = [[AVAudioPlayer alloc] initWithData:audio error:&error];
            self.player.delegate = self;
        }
        
        if (![self.player play]) {
            [self stopPlaying];
            [self showPlaybackError:error];
            return;
        }
        
        [self updateCellForSound:sound];
    }];
}

- (void)stopPlaying
{
    Sound *sound = self.currentSound;
    
    self.player.delegate = nil;
    [self.player stop];
    self.player = nil;
    self.currentSound = nil;
    
    [self updateCellForSound:sound];
}

- (void)showPlaybackError:(NSError *)error
{
    NSLog(@"Error playing sound: %@", error);
    
    NSString *title = @"Não Foi Possível Tocar o Som";
    NSString *message = @"Verifique a sua conexão com a internet e tente novamente.";
    if ([error.domain isEqualToString:NSURLErrorDomain] && error.code == NSURLErrorFileDoesNotExist) {
        title = @"Som Indisponível";
        message = @"Este som ainda não está no servidor.";
    }
    
    [[[UIAlertView alloc] initWithTitle:title message:message delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil] show];
}

- (void)audioPlayerDidFinishPlaying:(AVAudioPlayer *)player successfully:(BOOL)flag
{
    [self stopPlaying];
}

- (void)audioPlayerDecodeErrorDidOccur:(AVAudioPlayer *)player error:(NSError *)error
{
    [self stopPlaying];
    [self showPlaybackError:error];
}

// A phone call, for example.
- (void)audioPlayerBeginInterruption:(AVAudioPlayer *)player
{
    [self stopPlaying];
}

#pragma mark - Table view data source

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section
{
    return [self.visibleSounds count];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    static NSString *cellIdentifier = @"SoundCell";
    
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellIdentifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellIdentifier];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:16];
    }
    
    Sound *sound = [self.visibleSounds objectAtIndex:indexPath.row];
    cell.textLabel.text = sound->title;
    cell.detailTextLabel.text = sound->authorName;
    [self updateAccessoryOfCell:cell forSound:sound];
    
    return cell;
}

- (void)updateCellForSound:(Sound *)sound
{
    // The search may have hidden the sound that is playing.
    NSUInteger row = sound ? [self.visibleSounds indexOfObjectIdenticalTo:sound] : NSNotFound;
    if (self.visibleSounds == nil || row == NSNotFound) {
        return;
    }
    
    // Gives nil, and does nothing, when the row is off screen.
    UITableViewCell *cell = [self.tableView cellForRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0]];
    [self updateAccessoryOfCell:cell forSound:sound];
}

- (void)updateAccessoryOfCell:(UITableViewCell *)cell forSound:(Sound *)sound
{
    if (sound != self.currentSound) {
        cell.accessoryView = nil;
    } else if (self.player) {
        cell.accessoryView = [[UIImageView alloc] initWithImage:[UIImage imageNamed:@"speaker_icon.png"]];
    } else {
        UIActivityIndicatorView *spinner = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
        [spinner startAnimating];
        cell.accessoryView = spinner;
    }
}

#pragma mark - Table view delegate

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath
{
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    
    Sound *sound = [self.visibleSounds objectAtIndex:indexPath.row];
    if (sound == self.currentSound) {
        [self stopPlaying];
    } else {
        [self playSound:sound];
    }
}

@end
