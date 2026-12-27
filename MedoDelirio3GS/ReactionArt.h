//
//  ReactionArt.h
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/27/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import <UIKit/UIKit.h>

@class Reaction;

// Draws the reaction cards. Each card becomes a single flat picture, because rounding corners and
// drawing shadows while the grid scrolls is too much for a 3GS. Safe to use off the main thread.
@interface ReactionArt : NSObject

+ (CGSize)cardSize;

// Without a photo, the card gets a plain color.
+ (UIImage *)cardForReaction:(Reaction *)reaction photo:(UIImage *)photo;

// The plain color, for when there's no photo.
+ (UIImage *)backgroundForReaction:(Reaction *)reaction size:(CGSize)size;

// Reads a picture no wider than the given number of pixels, without opening the full one.
// Gives nil when iOS can't read it. iOS 5 doesn't know WebP, for example.
+ (UIImage *)photoWithData:(NSData *)data pixelWidth:(CGFloat)pixelWidth;

@end
