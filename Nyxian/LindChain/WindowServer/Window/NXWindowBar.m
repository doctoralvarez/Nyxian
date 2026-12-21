/*
 SPDX-License-Identifier: LicenseRef-EPSL-1.1

 Copyright (C) 2025 - 2026 emexlab

 This file is part of Nyxian.

 Licensed under the emexLabs Public Source License, version 1.1
 (EPSL 1.1).

 Private use and modification are permitted under the license.
 Redistribution of source or binaries, modified or unmodified,
 requires prior written permission from emexLabs.

 External deployment is subject to the source-availability
 requirements and other conditions of the license.

 Provided "AS IS", without warranty, to the extent permitted by law.

 See LICENSE for the full license terms.
*/

/*
 Fork doctoralvarez/Nyxian — version 1.2.0
 Changelog:
  - 1.2.0 (2026-12-20): a button at the right with iOS's own list of audio
    devices, to connect the AirPods without leaving the app.
  - 1.1.0 (2026-11-18): iPad-only layout checks now ask NXForkIsPadLayout(),
      so iPhone Duo's large inner screen gets the iPad layout too.
  - 1.0.0 (2026-11-17): iPhone: the title bar is 32 pt high instead of 50
    (more room for the app) with a smaller title, and shows close (red) and
    minimize (yellow) buttons at the left, like the iPad shows close and
    maximize. Pulling the bar down still minimizes.
*/

#import <AVKit/AVKit.h>
#import <LindChain/WindowServer/Window/NXWindowBar.h>
#import <LindChain/WindowServer/NXWindowServer.h>

static inline UIColor *RGBHex(uint32_t hex)
{
    return [UIColor colorWithRed:((hex >> 16) & 0xFF) / 255.0 green:((hex >>  8) & 0xFF) / 255.0 blue:( hex & 0xFF) / 255.0 alpha:1.0];
}

@implementation NXWindowBar {
    UIView *_bottomBorder;
    
    UIView *_dotContainer;
    UIStackView *_buttonStack;
    
    NSLayoutConstraint *_islandWidthConstraint;
    NSLayoutConstraint *_islandHeightConstraint;
    NSLayoutConstraint *_windowBarHeightConstraint;
    
    BOOL _islandExpanded;
    NSTimer *_collapseTimer;
    
    UIView *_closeDot;
    UIView *_maxDot;
    UIView *_safeAreaFill;
    
    UILabel *_titleLabel;
}

- (instancetype)initWithTitle:(NSString *)title
            withCloseCallback:(void (^)(void))closeCallback
         withMaximizeCallback:(void (^)(void))maximizeCallback
{
    self = [super init];
    if (!self) return nil;
    
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.clipsToBounds = NO;
    
    BOOL isiPad  = (NXForkIsPadLayout());
    /* fork: a lower bar on iPhone leaves more room for the app */
    CGFloat barH = isiPad ? 38.0 : 32.0;
    
    _safeAreaFill = [[UIView alloc] init];
    _safeAreaFill.translatesAutoresizingMaskIntoConstraints = NO;
    _safeAreaFill.backgroundColor = UIColor.quaternarySystemFillColor;
    [self addSubview:_safeAreaFill];
    
    [NSLayoutConstraint activateConstraints:@[
        [_safeAreaFill.topAnchor constraintEqualToAnchor:self.topAnchor],
        [_safeAreaFill.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [_safeAreaFill.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [_safeAreaFill.heightAnchor constraintEqualToConstant:0],
    ]];
    
    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
    UIVisualEffectView *blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
    blurView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:blurView];
    [NSLayoutConstraint activateConstraints:@[
        [blurView.topAnchor constraintEqualToAnchor:self.topAnchor],
        [blurView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
        [blurView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [blurView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
    ]];
    
    _titleLabel = [[UILabel alloc] init];
    _titleLabel.text = title;
    _titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _titleLabel.textAlignment = NSTextAlignmentCenter;
    _titleLabel.font = [UIFont systemFontOfSize:isiPad ? 13 : 14 weight:UIFontWeightSemibold];
    [self addSubview:_titleLabel];
    
    UIView *border = [[UIView alloc] init];
    border.translatesAutoresizingMaskIntoConstraints = NO;
    border.backgroundColor = UIColor.systemGray3Color;
    [self addSubview:border];
    _bottomBorder = border;
    
    _windowBarHeightConstraint = [self.heightAnchor constraintEqualToConstant:barH];
    _windowBarHeightConstraint.active = YES;
    
    if(NXForkIsPadLayout())
    {
        [_titleLabel.centerYAnchor constraintEqualToAnchor:self.bottomAnchor constant:-19.0].active = YES;
    }
    else
    {
        [_titleLabel.centerYAnchor constraintEqualToAnchor:self.centerYAnchor].active = YES;
    }
    
    [NSLayoutConstraint activateConstraints:@[
        [_titleLabel.centerXAnchor constraintEqualToAnchor:self.centerXAnchor],
        [border.heightAnchor constraintEqualToConstant:0.5],
        [border.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [border.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [border.bottomAnchor constraintEqualToAnchor:self.bottomAnchor],
    ]];
    
    if(isiPad)
    {
        _islandExpanded = NO;
        
        UIVisualEffect *effect;
        if(@available(iOS 26.0, *))
        {
            effect = [UIGlassEffect effectWithStyle:UIGlassEffectStyleClear];
        }
        else
        {
            effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
        }
        
        UIVisualEffectView *island = [[UIVisualEffectView alloc] initWithEffect:effect];
        island.translatesAutoresizingMaskIntoConstraints = NO;
        island.clipsToBounds = YES;
        
        /* FIXME: weird liquid glass artifacts get rendered... */
        island.layer.cornerRadius = 13.0;
        island.layer.cornerCurve = kCACornerCurveContinuous;
        
        [self addSubview:island];
        _buttonIsland = island;
        
        UIView *dotContainer = [[UIView alloc] init];
        dotContainer.translatesAutoresizingMaskIntoConstraints = NO;
        [island.contentView addSubview:dotContainer];
        _dotContainer = dotContainer;
        
        _closeDot = [self _dotWithColor:RGBHex(0xFF5F57)];
        _maxDot = [self _dotWithColor:RGBHex(0x28C840)];
        [dotContainer addSubview:_closeDot];
        [dotContainer addSubview:_maxDot];
        
        [NSLayoutConstraint activateConstraints:@[
            [_closeDot.leadingAnchor constraintEqualToAnchor:dotContainer.leadingAnchor],
            [_closeDot.centerYAnchor constraintEqualToAnchor:dotContainer.centerYAnchor],
            [_closeDot.widthAnchor constraintEqualToConstant:9.0],
            [_closeDot.heightAnchor constraintEqualToConstant:9.0],
            [_maxDot.leadingAnchor constraintEqualToAnchor:_closeDot.trailingAnchor constant:6.0],
            [_maxDot.trailingAnchor constraintEqualToAnchor:dotContainer.trailingAnchor],
            [_maxDot.centerYAnchor constraintEqualToAnchor:dotContainer.centerYAnchor],
            [_maxDot.widthAnchor constraintEqualToConstant:9.0],
            [_maxDot.heightAnchor constraintEqualToConstant:9.0],
            [dotContainer.centerXAnchor constraintEqualToAnchor:island.centerXAnchor],
            [dotContainer.centerYAnchor constraintEqualToAnchor:island.centerYAnchor],
        ]];
        
        _closeButton = [self _islandButtonWithImage:@"xmark.circle.fill" withBackgroundColor:RGBHex(0xFF5F57) /*borderColor:UIColor.systemRedColor*/ callback:closeCallback];
        
        __weak typeof(self) weakSelf = self;
        _maximizeButton = [self _islandButtonWithImage:@"arrow.up.left.and.arrow.down.right.circle.fill" withBackgroundColor:RGBHex(0x28C840) /*borderColor:UIColor.systemGreenColor*/ callback:^{
            maximizeCallback();
            
            __strong typeof(self) strongSelf = weakSelf;
            if(strongSelf != nil)
            {
                [strongSelf collapseIsland];
            }
        }];
        
        UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[_closeButton, _maximizeButton]];
        stack.axis = UILayoutConstraintAxisHorizontal;
        stack.spacing = 8;
        stack.alignment = UIStackViewAlignmentCenter;
        stack.translatesAutoresizingMaskIntoConstraints = NO;
        stack.alpha = 0.0;
        stack.transform = CGAffineTransformMakeScale(0.5, 0.5);
        [island.contentView addSubview:stack];
        _buttonStack = stack;
        
        [NSLayoutConstraint activateConstraints:@[
            [stack.centerXAnchor constraintEqualToAnchor:island.centerXAnchor],
            [stack.centerYAnchor constraintEqualToAnchor:island.centerYAnchor],
            [_closeButton.widthAnchor constraintEqualToConstant:30.0],
            [_closeButton.heightAnchor constraintEqualToConstant:30.0],
            [_maximizeButton.widthAnchor constraintEqualToConstant:30.0],
            [_maximizeButton.heightAnchor constraintEqualToConstant:30.0],
        ]];
        
        _islandWidthConstraint = [island.widthAnchor  constraintEqualToConstant:48.0];
        _islandHeightConstraint = [island.heightAnchor constraintEqualToConstant:26.0];
        [NSLayoutConstraint activateConstraints:@[
            [island.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:6],
            [island.topAnchor constraintEqualToAnchor:_titleLabel.centerYAnchor constant:-13.0],
            _islandWidthConstraint,
            _islandHeightConstraint,
        ]];
        
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleTap:)];
        [island.contentView addGestureRecognizer:tap];
        
        UITapGestureRecognizer *bgTap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleBackgroundTap:)];
        bgTap.cancelsTouchesInView = NO;
        [self addGestureRecognizer:bgTap];
    }
    
    if(!isiPad)
    {
        /* fork: close and minimize at the left, like close and maximize on iPad */
        _closeButton = [self _phoneButtonWithImage:@"xmark.circle.fill" color:RGBHex(0xFF5F57) callback:closeCallback];
        __weak typeof(self) weakSelf = self;
        _minimizeButton = [self _phoneButtonWithImage:@"minus.circle.fill" color:RGBHex(0xFEBC2E) callback:^{
            void (^minimize)(void) = weakSelf.minimizeCallback;
            if(minimize) minimize();
        }];
        UIStackView *phoneStack = [[UIStackView alloc] initWithArrangedSubviews:@[_closeButton, _minimizeButton]];
        phoneStack.translatesAutoresizingMaskIntoConstraints = NO;
        phoneStack.axis = UILayoutConstraintAxisHorizontal;
        phoneStack.spacing = 10.0;
        [self addSubview:phoneStack];
        [NSLayoutConstraint activateConstraints:@[
            [phoneStack.leadingAnchor constraintEqualToAnchor:self.leadingAnchor constant:10.0],
            [phoneStack.centerYAnchor constraintEqualToAnchor:self.centerYAnchor],
            [_closeButton.widthAnchor constraintEqualToConstant:24.0],
            [_closeButton.heightAnchor constraintEqualToConstant:24.0],
            [_minimizeButton.widthAnchor constraintEqualToConstant:24.0],
            [_minimizeButton.heightAnchor constraintEqualToConstant:24.0],
            /* the title never runs under the buttons */
            [_titleLabel.leadingAnchor constraintGreaterThanOrEqualToAnchor:phoneStack.trailingAnchor constant:8.0],
        ]];
    }
    
    /* fork: AirPods, speakers... iOS shows its list and connects the one picked */
    AVRoutePickerView *routePicker = [[AVRoutePickerView alloc] init];
    routePicker.translatesAutoresizingMaskIntoConstraints = NO;
    routePicker.prioritizesVideoDevices = NO;
    routePicker.tintColor = UIColor.secondaryLabelColor;
    routePicker.activeTintColor = UIColor.systemBlueColor;
    routePicker.accessibilityLabel = @"Audio devices";
    [self addSubview:routePicker];
    [NSLayoutConstraint activateConstraints:@[
        [routePicker.trailingAnchor constraintEqualToAnchor:self.trailingAnchor constant:-10.0],
        [routePicker.centerYAnchor constraintEqualToAnchor:_titleLabel.centerYAnchor],
        [routePicker.widthAnchor constraintEqualToConstant:28.0],
        [routePicker.heightAnchor constraintEqualToConstant:28.0],
        [_titleLabel.trailingAnchor constraintLessThanOrEqualToAnchor:routePicker.leadingAnchor constant:-8.0],
    ]];
    
    UIBlurEffect *barBlur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemThickMaterial];
    UIVisualEffectView *barBackground = [[UIVisualEffectView alloc] initWithEffect:barBlur];
    barBackground.frame = self.bounds;
    barBackground.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self insertSubview:barBackground atIndex:0];
    
    return self;
}

- (void)handleTap:(UILongPressGestureRecognizer *)gr
{
    if(gr.state == UIGestureRecognizerStateRecognized)
    {
        [self expandIsland];
    }
}

- (void)handleBackgroundTap:(UITapGestureRecognizer *)gr
{
    if(!_islandExpanded)
    {
        return;
    }
    
    CGPoint pt = [gr locationInView:self];
    BOOL insideIsland = [_buttonIsland pointInside:[self convertPoint:pt toView:_buttonIsland] withEvent:nil];
    
    if(!insideIsland)
    {
        [self collapseIsland];
    }
}

- (void)expandIsland
{
    if(_islandExpanded)
    {
        [self resetCollapseTimer];
        return;
    }
    _islandExpanded = YES;
    
    UIView *layoutRoot = _buttonIsland.superview ?: self;
    
    [layoutRoot layoutIfNeeded];
    [UIView animateWithDuration:0.44 delay:0 usingSpringWithDamping:0.60 initialSpringVelocity:0.6 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
        [self layoutIfNeeded];
        
        self->_dotContainer.alpha = 0.0;
        self->_dotContainer.transform = CGAffineTransformMakeScale(0.3, 0.3);
        self->_buttonStack.alpha = 1.0;
        self->_buttonStack.transform = CGAffineTransformIdentity;
        
        self->_islandWidthConstraint.constant  = 90.0;
        self->_islandHeightConstraint.constant = 50.0;
        self->_buttonIsland.layer.cornerRadius = 25.0;
        
        [layoutRoot layoutIfNeeded];
    } completion:nil];
    
    [self resetCollapseTimer];
}

- (void)collapseIsland
{
    if(!_islandExpanded)
    {
        return;
    }
    
    _islandExpanded = NO;
    
    [_collapseTimer invalidate];
    _collapseTimer = nil;
    
    UIView *layoutRoot = _buttonIsland.superview ?: self;
    
    [layoutRoot layoutIfNeeded];
    [UIView animateWithDuration:0.34 delay:0 usingSpringWithDamping:0.78 initialSpringVelocity:0.2 options:UIViewAnimationOptionBeginFromCurrentState animations:^{
        [self layoutIfNeeded];
        
        self->_buttonIsland.layer.cornerRadius = 13.0;
        self->_dotContainer.alpha = 1.0;
        self->_dotContainer.transform = CGAffineTransformIdentity;
        self->_buttonStack.alpha = 0.0;
        self->_buttonStack.transform = CGAffineTransformMakeScale(0.5, 0.5);
        
        self->_islandWidthConstraint.constant = 48.0;
        self->_islandHeightConstraint.constant = 26.0;
        
        [layoutRoot layoutIfNeeded];
    } completion:nil];
}

- (void)resetCollapseTimer
{
    [_collapseTimer invalidate];
    _collapseTimer = [NSTimer scheduledTimerWithTimeInterval:3.0 target:self selector:@selector(collapseTimerFired) userInfo:nil repeats:NO];
}

- (void)collapseTimerFired
{
    [self collapseIsland];
}

- (UIView *)_dotWithColor:(UIColor *)color
{
    UIView *dot = [[UIView alloc] init];
    dot.translatesAutoresizingMaskIntoConstraints = NO;
    dot.backgroundColor = color;
    dot.layer.cornerRadius = 9.0 / 2.0;
    return dot;
}

- (NXHitSurfaceButton *)_islandButtonWithImage:(NSString *)name
                           withBackgroundColor:(UIColor*)backgroundColor
                                      callback:(void (^)(void))callback
{
    UIButtonConfiguration *cfg = [UIButtonConfiguration plainButtonConfiguration];
    cfg.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:20 weight:UIImageSymbolWeightSemibold];
    cfg.image = [UIImage systemImageNamed:name];
    cfg.baseForegroundColor = backgroundColor;
    
    NXHitSurfaceButton *btn = [NXHitSurfaceButton buttonWithConfiguration:cfg primaryAction:nil];
    btn.hitSurface = UIEdgeInsetsMake(-14, -14, -14, -14);
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    
    if(callback)
    {
        [btn addAction:[UIAction actionWithHandler:^(__kindof UIAction *a) {
            [self resetCollapseTimer];
            callback();
        }] forControlEvents:UIControlEventTouchUpInside];
    }
    return btn;
}

/* fork: an iPhone bar button (no island there) */
- (NXHitSurfaceButton *)_phoneButtonWithImage:(NSString *)name
                                        color:(UIColor *)color
                                     callback:(void (^)(void))callback
{
    UIButtonConfiguration *cfg = [UIButtonConfiguration plainButtonConfiguration];
    cfg.preferredSymbolConfigurationForImage = [UIImageSymbolConfiguration configurationWithPointSize:17 weight:UIImageSymbolWeightSemibold];
    cfg.image = [UIImage systemImageNamed:name];
    cfg.baseForegroundColor = color;
    cfg.contentInsets = NSDirectionalEdgeInsetsZero;
    
    NXHitSurfaceButton *btn = [NXHitSurfaceButton buttonWithConfiguration:cfg primaryAction:nil];
    btn.hitSurface = UIEdgeInsetsMake(-6, -6, -6, -6);
    btn.translatesAutoresizingMaskIntoConstraints = NO;
    if(callback)
    {
        [btn addAction:[UIAction actionWithHandler:^(__kindof UIAction *a) {
            callback();
        }] forControlEvents:UIControlEventTouchUpInside];
    }
    return btn;
}

- (void)changeFocus:(BOOL)focusState
{
    if(focusState)
    {
        [UIView animateWithDuration:0.11 delay:0 options:UIViewAnimationOptionCurveEaseIn animations:^{
            self->_closeDot.backgroundColor = UIColor.systemRedColor;
            self->_maxDot.backgroundColor = UIColor.systemGreenColor;
        } completion:nil];
    }
    else
    {
        [self collapseIsland];
        [UIView animateWithDuration:0.11 delay:0 options:UIViewAnimationOptionCurveEaseOut animations:^{
            self->_closeDot.backgroundColor = UIColor.systemGrayColor;
            self->_maxDot.backgroundColor = UIColor.systemGrayColor;
        } completion:nil];
    }
}

- (void)setFullscreen:(BOOL)fullscreen animated:(BOOL)animated
{
    if(NXForkIsPadLayout())
    {
        CGFloat safeTop = self.window.safeAreaInsets.top;
        CGFloat baseHeight = 38.0;
        
        CGFloat newHeight = fullscreen ? baseHeight + safeTop : baseHeight;
        
        void (^changes)(void) = ^{
            self->_windowBarHeightConstraint.constant = newHeight;
            [self layoutIfNeeded];
        };
        
        if(animated)
        {
            [UIView animateWithDuration:0.3 animations:changes];
        }
        else
        {
            changes();
        }
    }
}

- (NSString*)getTitle
{
    return _titleLabel.text;
}

- (void)setTitle:(NSString *)title
{
    _titleLabel.text = title;
}

- (void)dealloc
{
    [_collapseTimer invalidate];
    #if DEBUG
    NSLog(@"deallocated %@", self);
    #endif /* DEBUG */
}

- (UIView *)hitTest:(CGPoint)point
          withEvent:(UIEvent *)event
{
    if(_buttonIsland && !_buttonIsland.hidden)
    {
        CGPoint islandPoint = [self convertPoint:point toView:_buttonIsland];
        if([_buttonIsland pointInside:islandPoint withEvent:event])
        {
            return [_buttonIsland hitTest:islandPoint withEvent:event];
        }
    }
    return [super hitTest:point withEvent:event];
}

@end
