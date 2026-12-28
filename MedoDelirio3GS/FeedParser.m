//
//  FeedParser.m
//  MedoDelirio3GS
//
//  Created by Rafael Schmitt on 12/28/26.
//  Copyright (c) 2026 __MyCompanyName__. All rights reserved.
//

#import "FeedParser.h"
#import "Episode.h"

@interface FeedParser () <NSXMLParserDelegate>

@property (strong, nonatomic) NSMutableArray *episodes;
@property (strong, nonatomic) NSDateFormatter *dateFormatter;
@property (strong, nonatomic) NSCalendar *calendar;

// The texts and addresses of the episode being read, by the name of their elements. Nil outside of one.
@property (strong, nonatomic) NSMutableDictionary *values;

// Nil inside the elements that the app doesn't use, like the description, which is most of the feed.
@property (strong, nonatomic) NSMutableString *text;

- (Episode *)episodeFromValues;

@end

@implementation FeedParser

@synthesize episodes = _episodes;
@synthesize dateFormatter = _dateFormatter;
@synthesize calendar = _calendar;
@synthesize values = _values;
@synthesize text = _text;

+ (NSArray *)episodesFromData:(NSData *)data {
    if ([data length] == 0) {
        return nil;
    }
    
    FeedParser *feedParser = [[FeedParser alloc] init];
    NSXMLParser *parser = [[NSXMLParser alloc] initWithData:data];
    parser.delegate = feedParser;
    if (![parser parse] || [feedParser.episodes count] == 0) {
        return nil;
    }
    
    NSSortDescriptor *newestFirst = [NSSortDescriptor sortDescriptorWithKey:@"date" ascending:NO];
    return [feedParser.episodes sortedArrayUsingDescriptors:[NSArray arrayWithObject:newestFirst]];
}

- (id)init {
    self = [super init];
    if (self) {
        _episodes = [[NSMutableArray alloc] init];
        _calendar = [[NSCalendar alloc] initWithCalendarIdentifier:NSGregorianCalendar];
        _dateFormatter = [[NSDateFormatter alloc] init];
        _dateFormatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
        _dateFormatter.dateFormat = @"EEE, dd MMM yyyy HH:mm:ss Z";
    }
    return self;
}

// Gives nil when something essential is missing.
- (Episode *)episodeFromValues {
    // The same ids as the modern app's. "https://api.spreaker.com/episode/69980761" gives "69980761",
    // and the older "http://www.central3.com.br/?p=40097" gives "40097".
    NSCharacterSet *separators = [NSCharacterSet characterSetWithCharactersInString:@"/="];
    NSString *episodeId = [[[self.values objectForKey:@"guid"] componentsSeparatedByCharactersInSet:separators] lastObject];
    
    NSString *title = [self.values objectForKey:@"title"];
    NSString *dateText = [self.values objectForKey:@"pubDate"];
    NSDate *date = dateText ? [self.dateFormatter dateFromString:dateText] : nil;
    NSString *audioAddress = [self.values objectForKey:@"enclosure"];
    NSURL *audioURL = audioAddress ? [NSURL URLWithString:audioAddress] : nil;
    if ([episodeId length] == 0 || [title length] == 0 || !date || !audioURL) {
        return nil;
    }
    
    NSString *coverAddress = [self.values objectForKey:@"itunes:image"];
    return [[Episode alloc] initWithId:episodeId
                                 title:title
                                  date:date
                                  year:[[self.calendar components:NSYearCalendarUnit fromDate:date] year]
                              duration:[[self.values objectForKey:@"itunes:duration"] doubleValue]
                              audioURL:audioURL
                              coverURL:(coverAddress ? [NSURL URLWithString:coverAddress] : nil)];
}

#pragma mark - NSXMLParserDelegate

- (void)parser:(NSXMLParser *)parser didStartElement:(NSString *)elementName namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qName attributes:(NSDictionary *)attributes {
    self.text = nil;
    if ([elementName isEqualToString:@"item"]) {
        self.values = [NSMutableDictionary dictionary];
        return;
    }
    
    if ([elementName isEqualToString:@"enclosure"]) {
        [self.values setValue:[attributes objectForKey:@"url"] forKey:elementName];
    } else if ([elementName isEqualToString:@"itunes:image"]) {
        [self.values setValue:[attributes objectForKey:@"href"] forKey:elementName];
    } else if (self.values && ([elementName isEqualToString:@"title"] ||
                               [elementName isEqualToString:@"guid"] ||
                               [elementName isEqualToString:@"pubDate"] ||
                               [elementName isEqualToString:@"itunes:duration"])) {
        self.text = [NSMutableString string];
    }
}

- (void)parser:(NSXMLParser *)parser foundCharacters:(NSString *)string {
    [self.text appendString:string];
}

- (void)parser:(NSXMLParser *)parser foundCDATA:(NSData *)CDATABlock {
    if (self.text) {
        NSString *string = [[NSString alloc] initWithData:CDATABlock encoding:NSUTF8StringEncoding];
        [self.text appendString:(string ? string : @"")];
    }
}

- (void)parser:(NSXMLParser *)parser didEndElement:(NSString *)elementName namespaceURI:(NSString *)namespaceURI qualifiedName:(NSString *)qName {
    if ([elementName isEqualToString:@"item"]) {
        Episode *episode = [self episodeFromValues];
        if (episode) {
            [self.episodes addObject:episode];
        }
        self.values = nil;
    } else if (self.text) {
        NSString *trimmed = [self.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
        [self.values setObject:trimmed forKey:elementName];
    }
    self.text = nil;
}

@end
