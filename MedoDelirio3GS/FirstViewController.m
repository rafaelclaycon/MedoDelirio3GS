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

@interface FirstViewController () <UITableViewDelegate, AVAudioPlayerDelegate>

@property (strong, nonatomic) NSArray *sounds;

// The sound that was tapped. While its audio is still downloading, player is nil.
@property (strong, nonatomic) Sound *currentSound;
@property (strong, nonatomic) AVAudioPlayer *player;

- (void)loadSounds;
- (void)playSound:(Sound *)sound;
- (void)stopPlaying;
- (void)showPlaybackError:(NSError *)error;
- (void)updateCellForSound:(Sound *)sound;
- (void)updateAccessoryOfCell:(UITableViewCell *)cell forSound:(Sound *)sound;

@end

@implementation FirstViewController

@synthesize tableView = _tableView;
@synthesize sounds = _sounds;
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
    if (!self.sounds) {
        [self loadSounds];
    }
}

- (void)viewDidUnload
{
    [super viewDidUnload];
    self.tableView = nil;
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
        [self.tableView reloadData];
    }];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex
{
    if (buttonIndex != alertView.cancelButtonIndex) {
        [self loadSounds];
    }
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
    return [self.sounds count];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath
{
    static NSString *cellIdentifier = @"SoundCell";
    
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cellIdentifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:cellIdentifier];
        cell.textLabel.font = [UIFont boldSystemFontOfSize:16];
    }
    
    Sound *sound = [self.sounds objectAtIndex:indexPath.row];
    cell.textLabel.text = sound->title;
    cell.detailTextLabel.text = sound->authorName;
    [self updateAccessoryOfCell:cell forSound:sound];
    
    return cell;
}

- (void)updateCellForSound:(Sound *)sound
{
    if (!sound) {
        return;
    }
    
    // Gives nil, and does nothing, when the row is off screen.
    NSUInteger row = [self.sounds indexOfObjectIdenticalTo:sound];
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
    
    Sound *sound = [self.sounds objectAtIndex:indexPath.row];
    if (sound == self.currentSound) {
        [self stopPlaying];
    } else {
        [self playSound:sound];
    }
}

@end
