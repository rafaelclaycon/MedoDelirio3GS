//
//  AppDelegate.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/31/24.
//  Copyright (c) 2024 __MyCompanyName__. All rights reserved.
//

#import "AppDelegate.h"
#import "EpisodePlayer.h"
#import "SystemControls.h"

@interface AppDelegate ()

- (void)episodeDidFail;
- (void)saveProgress;

@end

@implementation AppDelegate

@synthesize window = _window;

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions
{
    [[SystemControls sharedControls] start];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(episodeDidFail)
                                                 name:EpisodePlayerDidFailNotification
                                               object:nil];
    return YES;
}

- (void)applicationDidEnterBackground:(UIApplication *)application
{
    [self saveProgress];
}

- (void)applicationWillTerminate:(UIApplication *)application
{
    [self saveProgress];
}

- (void)saveProgress
{
    [[EpisodePlayer sharedPlayer] saveProgress];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (void)episodeDidFail
{
    [[[UIAlertView alloc] initWithTitle:@"Não Foi Possível Tocar o Episódio"
                                message:@"Verifique a sua conexão com a internet e tente novamente."
                               delegate:nil
                      cancelButtonTitle:@"OK"
                      otherButtonTitles:nil] show];
}

@end
