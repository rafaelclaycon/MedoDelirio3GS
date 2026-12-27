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

@interface FirstViewController ()

@property (strong, nonatomic) NSArray *sounds;

- (void)loadSounds;

@end

@implementation FirstViewController

@synthesize tableView = _tableView;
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
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
    }
    
    Sound *sound = [self.sounds objectAtIndex:indexPath.row];
    cell.textLabel.text = sound->title;
    cell.detailTextLabel.text = sound->authorName;
    
    return cell;
}

@end
