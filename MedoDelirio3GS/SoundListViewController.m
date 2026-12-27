//
//  SoundListViewController.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "SoundListViewController.h"
#import <AVFoundation/AVFoundation.h>
#import "MD3APIClient.h"
#import "Sound.h"

// The list that played last.
static __weak SoundListViewController *playingList = nil;

@interface SoundListViewController () <AVAudioPlayerDelegate>

// The sound that was tapped. While its audio is still downloading, player is nil.
@property (strong, nonatomic) Sound *currentSound;
@property (strong, nonatomic) AVAudioPlayer *player;

- (void)playSound:(Sound *)sound;
- (void)showPlaybackError:(NSError *)error;
- (void)updateCellForSound:(Sound *)sound;
- (void)updateAccessoryOfCell:(UITableViewCell *)cell forSound:(Sound *)sound;

@end

@implementation SoundListViewController

@synthesize tableView = _tableView;
@synthesize visibleSounds = _visibleSounds;
@synthesize currentSound = _currentSound;
@synthesize player = _player;

#pragma mark - View lifecycle

- (void)viewDidLoad
{
    [super viewDidLoad];
    
    // Vírgulas play even with the iPhone on silent.
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:NULL];
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    self.tableView = nil;
}

- (BOOL)shouldAutorotateToInterfaceOrientation:(UIInterfaceOrientation)interfaceOrientation
{
    return (interfaceOrientation != UIInterfaceOrientationPortraitUpsideDown);
}

#pragma mark - Playback

- (void)playSound:(Sound *)sound
{
    // Only one list plays at a time.
    [playingList stopPlaying];
    playingList = self;
    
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
    // A search may have hidden the sound that is playing.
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
