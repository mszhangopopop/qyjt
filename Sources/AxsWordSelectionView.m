#import "AxsWordSelectionView.h"
#import "AxsWordTokenView.h"

@interface AxsWordSelectionView ()


- (void)addWordTokensForLine:(NSString *)line;
- (BOOL)isWordCharacter:(unichar)character;
- (BOOL)isCJKCharacter:(unichar)character;
- (void)buildTokenViews;
- (void)layoutTokenViews;
- (void)toggleTokenAtIndex:(NSUInteger)index;
- (void)handleSelectionPan:(UIPanGestureRecognizer *)gesture;
- (NSUInteger)tokenIndexAtPoint:(CGPoint)point;
- (void)applySelection;
- (void)notifySelectionChange;

@end

@implementation AxsWordSelectionView {
    NSMutableArray *_tokens;
    NSMutableArray *_tokenViews;
    NSMutableIndexSet *_selectedIndexes;
    NSMutableIndexSet *_gestureOriginIndexes;
    NSUInteger _gestureAnchor;
    BOOL _gestureSelecting;
    UIPanGestureRecognizer *_selectionPan;
    void (^_selectionChangedHandler)(NSString *selectedText);
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _tokens = [NSMutableArray array];
        _tokenViews = [NSMutableArray array];
        _selectedIndexes = [NSMutableIndexSet indexSet];
        self.alwaysBounceVertical = YES;
        self.showsVerticalScrollIndicator = YES;
        _selectionPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleSelectionPan:)];
        _selectionPan.delegate = (id<UIGestureRecognizerDelegate>)self;
        [self addGestureRecognizer:_selectionPan];
    }
    return self;
}

- (void)setFullText:(NSString *)fullText {
    [_tokenViews makeObjectsPerformSelector:@selector(removeFromSuperview)];
    [_tokens removeAllObjects];
    [_tokenViews removeAllObjects];
    [_selectedIndexes removeAllIndexes];
    if (fullText.length != 0) {
        NSArray<NSString *> *lines = [fullText componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
        NSUInteger count = lines.count;
        for (NSUInteger i = 0; i < count; i++) {
            NSString *line = lines[i];
            if (line.length != 0) {
                [self addWordTokensForLine:line];
            }
            if (i < count - 1) {
                [_tokens addObject:@{@"type": @"newline"}];
            }
        }
        [self buildTokenViews];
    }
}

- (void)addWordTokensForLine:(NSString *)line {
    NSMutableString *currentWord = [NSMutableString string];
    NSUInteger wordStart = NSNotFound;
    NSUInteger length = line.length;
    for (NSUInteger i = 0; i < length; i++) {
        unichar character = [line characterAtIndex:i];
        NSString *characterString = [line substringWithRange:NSMakeRange(i, 1)];
        if (![self isWordCharacter:character]) {
            if (currentWord.length != 0) {
                [_tokens addObject:@{
                    @"type": @"word",
                    @"text": [currentWord copy],
                    @"range": [NSValue valueWithRange:NSMakeRange(wordStart, i - wordStart)],
                }];
                [currentWord setString:@""];
                wordStart = NSNotFound;
            }
            if ([self isCJKCharacter:character]) {
                [_tokens addObject:@{
                    @"type": @"word",
                    @"text": characterString,
                    @"range": [NSValue valueWithRange:NSMakeRange(i, 1)],
                }];
            } else if (character == 0x20 || character == 0x09) {
                [_tokens addObject:@{
                    @"type": @"space",
                    @"text": @" ",
                    @"range": [NSValue valueWithRange:NSMakeRange(i, 1)],
                }];
            } else {
                [_tokens addObject:@{
                    @"type": @"word",
                    @"text": characterString,
                    @"range": [NSValue valueWithRange:NSMakeRange(i, 1)],
                }];
            }
        } else {
            if (wordStart == NSNotFound) {
                wordStart = i;
            }
            [currentWord appendString:characterString];
        }
    }
    if (currentWord.length != 0) {
        [_tokens addObject:@{
            @"type": @"word",
            @"text": [currentWord copy],
            @"range": [NSValue valueWithRange:NSMakeRange(wordStart, length - wordStart)],
        }];
    }
}

- (BOOL)isWordCharacter:(unichar)character {
    return (((uint32_t)(character & 0xffdf) - 0x41) < 0x1a) || (((uint32_t)character - 0x30) < 10);
}

- (BOOL)isCJKCharacter:(unichar)character {
    return (((uint32_t)character - 0x4e00) >> 9 < 0x29) || (((uint32_t)character - 0x3400) >> 6 < 0x67);
}

- (void)buildTokenViews {
    NSUInteger count = _tokens.count;
    for (NSUInteger i = 0; i < count; i++) {
        NSDictionary *token = _tokens[i];
        if ([token[@"type"] isEqualToString:@"word"]) {
            AxsWordTokenView *tokenView = [AxsWordTokenView buttonWithType:UIButtonTypeCustom];
            [tokenView setTitle:token[@"text"] forState:UIControlStateNormal];
            [tokenView sizeToFit];
            tokenView.tokenRange = [token[@"range"] rangeValue];
            tokenView.tokenIndex = i;
            __weak typeof(self) weakSelf = self;
            __weak typeof(tokenView) weakTokenView = tokenView;
            tokenView.tapHandler = ^{
                __strong typeof(weakSelf) strongSelf = weakSelf;
                __strong typeof(weakTokenView) strongTokenView = weakTokenView;
                if (strongSelf && strongTokenView) {
                    [strongSelf toggleTokenAtIndex:strongTokenView.tokenIndex];
                }
            };
            [_tokenViews addObject:tokenView];
            [self addSubview:tokenView];
        }
    }
    [self layoutTokenViews];
}

- (void)layoutTokenViews {
    CGFloat maxWidth = 300.0;
    if (self.bounds.size.width - 24.0 >= 100.0) {
        maxWidth = self.bounds.size.width - 24.0;
    }
    CGFloat x = 12.0;
    CGFloat y = 12.0;
    CGFloat lineHeight = 0.0;
    NSUInteger viewIndex = 0;
    for (NSDictionary *token in _tokens) {
        NSString *type = token[@"type"];
        if ([type isEqualToString:@"newline"]) {
            y += lineHeight > 0.0 ? lineHeight + 8.0 : 36.0;
            x = 12.0;
            lineHeight = 0.0;
        } else if ([type isEqualToString:@"space"]) {
            x += 6.0;
        } else if (viewIndex < _tokenViews.count) {
            AxsWordTokenView *tokenView = _tokenViews[viewIndex];
            CGFloat width = tokenView.frame.size.width;
            CGFloat height = tokenView.frame.size.height;
            CGFloat viewX;
            CGFloat previousLineHeight = 0.0;
            if (x + width <= maxWidth) {
                viewX = x;
                previousLineHeight = lineHeight;
            } else {
                y += lineHeight + 6.0;
                viewX = 12.0;
            }
            tokenView.frame = CGRectMake(viewX, y, width, height);
            x = viewX + width + 6.0;
            lineHeight = MAX(height, previousLineHeight);
            viewIndex += 1;
        }
    }
    self.contentSize = CGSizeMake(self.bounds.size.width, y + lineHeight + 40.0 + 16.0);
}

- (void)toggleTokenAtIndex:(NSUInteger)index {
    if (index == NSNotFound || _tokens.count <= index) {
        return;
    }
    if (![_selectedIndexes containsIndex:index]) {
        [_selectedIndexes addIndex:index];
    } else {
        [_selectedIndexes removeIndex:index];
    }
    [self applySelection];
    [self notifySelectionChange];
}

- (void)handleSelectionPan:(UIPanGestureRecognizer *)gesture {
    CGPoint point = [gesture locationInView:self];
    UIGestureRecognizerState state = gesture.state;
    if (state == UIGestureRecognizerStateEnded || state == UIGestureRecognizerStateCancelled) {
        _gestureOriginIndexes = nil;
        self.scrollEnabled = YES;
        [self notifySelectionChange];
        return;
    }
    if (state == UIGestureRecognizerStateChanged) {
        NSUInteger index = [self tokenIndexAtPoint:point];
        if (index == NSNotFound) {
            return;
        }
        NSUInteger low = MIN(_gestureAnchor, index);
        NSUInteger high = MAX(_gestureAnchor, index);
        [_selectedIndexes removeAllIndexes];
        [_selectedIndexes addIndexes:_gestureOriginIndexes];
        for (NSUInteger i = low; i <= high; i++) {
            if (_tokens.count <= i) {
                break;
            }
            if (!_gestureSelecting) {
                [_selectedIndexes removeIndex:i];
            } else {
                [_selectedIndexes addIndex:i];
            }
        }
    } else {
        if (state != UIGestureRecognizerStateBegan) {
            return;
        }
        NSUInteger index = [self tokenIndexAtPoint:point];
        if (index == NSNotFound) {
            return;
        }
        _gestureAnchor = index;
        _gestureSelecting = ![_selectedIndexes containsIndex:index];
        _gestureOriginIndexes = [_selectedIndexes mutableCopy];
        self.scrollEnabled = NO;
        if (!_gestureSelecting) {
            [_selectedIndexes removeIndex:index];
        } else {
            [_selectedIndexes addIndex:index];
        }
    }
    [self applySelection];
}

- (NSUInteger)tokenIndexAtPoint:(CGPoint)point {
    for (AxsWordTokenView *tokenView in _tokenViews) {
        if (CGRectContainsPoint(CGRectInset(tokenView.frame, -4.0, -4.0), point)) {
            return tokenView.tokenIndex;
        }
    }
    return NSNotFound;
}

- (void)applySelection {
    for (AxsWordTokenView *tokenView in _tokenViews) {
        tokenView.tokenSelected = [_selectedIndexes containsIndex:tokenView.tokenIndex];
    }
}

- (void)notifySelectionChange {
    if (self.selectionChangedHandler) {
        self.selectionChangedHandler(self.selectedText);
    }
}

- (NSString *)selectedText {
    if (_selectedIndexes.count == 0) {
        return @"";
    }
    NSMutableString *result = [NSMutableString string];
    NSUInteger index = [_selectedIndexes firstIndex];
    while (index != NSNotFound) {
        NSDictionary *token = _tokens[index];
        NSString *type = token[@"type"];
        if ([type isEqualToString:@"newline"]) {
            [result appendString:@"\n"];
        } else if ([type isEqualToString:@"space"]) {
            [result appendString:@" "];
        } else {
            [result appendString:token[@"text"]];
        }
        index = [_selectedIndexes indexGreaterThanIndex:index];
    }
    return result;
}

- (void)resetSelection {
    [_selectedIndexes removeAllIndexes];
    [self applySelection];
}

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)gestureRecognizer {
    if (gestureRecognizer != _selectionPan) {
        return YES;
    }
    CGPoint velocity = [(UIPanGestureRecognizer *)gestureRecognizer velocityInView:self];
    return fabs(velocity.y) <= fabs(velocity.x) * 1.5;
}

@end
