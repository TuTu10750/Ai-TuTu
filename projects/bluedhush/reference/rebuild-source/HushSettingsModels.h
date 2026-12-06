// HushSettingsModels.h — 设置面板模型类（接口由 classes.json 生成；关键类手写实现）
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface HushGlassView : UIVisualEffectView {
    BOOL _hushApplied;
    BOOL _hushAppliedDark;
    int _hushTryCount;
    BOOL _hushSystemGlass;
    BOOL _hushLogged;
    BOOL _hushDumpLogged;
    BOOL _hushIsButton;
    UIColor * _hushBtnTint;
    BOOL _hushBtnMuted;
    BOOL _hushDense;
    UIImageView * _hushFace;
    double _hushFaceRadius;
    BOOL _hushFaceDark;
    long long _hushFaceTone;
    UIColor * _hushFaceTint;
    long long _hushFaceToneKey;
    UIColor * _hushFaceTintKey;
}
- (id)init;
- (void)hushTryInteractiveGlass;
- (void)hushSetButtonStyleWithTint:(id)p0;
- (void)hushSetButtonStyleMuted;
- (void)hushSetDenseCardStyle;
- (void)hushApplyGlassDecorations;
- (void)hushUpdateFaceIfNeeded;
- (void)layoutSubviews;
- (void)didMoveToWindow;
- (void)traitCollectionDidChange:(id)p0;
- (void)hushDegradeToSystemMaterial;
- (void)hushApplyGlassIfNeeded;
@end

@interface HushCardHostVC : UIViewController {
    id _hushSaveBlock;
    id _hushLeftBlock;
    id _hushOKBlock;
    id _hushCancelBlock;
    UIView * _hushCardView;
    CGPoint _hushCardBaseCenter;
}
@property (copy, nonatomic) id hushSaveBlock;
@property (copy, nonatomic) id hushLeftBlock;
@property (copy, nonatomic) id hushOKBlock;
@property (copy, nonatomic) id hushCancelBlock;
@property (strong, nonatomic) UIView * hushCardView;
@property (nonatomic) CGPoint hushCardBaseCenter;
- (void)hushDimTapped;
- (void)hushSaveTapped;
- (void)hushLeftTapped;
- (void)hushOKTapped;
- (void)viewDidLoad;
- (void)dealloc;
- (void)hushKeyboardWillChange:(id)p0;
- (void)viewWillAppear:(BOOL)p0;
- (id)hushSaveBlock;
- (void)setHushSaveBlock:(id)p0;
- (id)hushLeftBlock;
- (void)setHushLeftBlock:(id)p0;
- (id)hushOKBlock;
- (void)setHushOKBlock:(id)p0;
- (id)hushCancelBlock;
- (void)setHushCancelBlock:(id)p0;
- (id)hushCardView;
- (void)setHushCardView:(id)p0;
- (CGPoint)hushCardBaseCenter;
- (void)setHushCardBaseCenter:(CGPoint)p0;
@end

@interface HushPillButton : UIButton {
    BOOL _hushCircle;
    HushGlassView * _hushGlass;
}
@property (strong, nonatomic) HushGlassView * hushGlass;
@property (nonatomic) BOOL hushCircle;
- (void)layoutSubviews;
- (void)setHighlighted:(BOOL)p0;
- (id)hushGlass;
- (void)setHushGlass:(id)p0;
- (BOOL)hushCircle;
- (void)setHushCircle:(BOOL)p0;
@end

@interface HushGlassFaceView : UIImageView {
    double _faceRadius;
    long long _faceTone;
    UIColor * _faceTint;
}
@property (nonatomic) double faceRadius;
@property (nonatomic) long long faceTone;
@property (strong, nonatomic) UIColor * faceTint;
- (void)traitCollectionDidChange:(id)p0;
- (double)faceRadius;
- (void)setFaceRadius:(double)p0;
- (long long)faceTone;
- (void)setFaceTone:(long long)p0;
- (id)faceTint;
- (void)setFaceTint:(id)p0;
@end

@interface HushMenuCarrierButton : UIButton {
}
- (void)setHighlighted:(BOOL)p0;
@end

@interface HushMenuLPDelegate : NSObject {
    id _provider;
    __weak UIView * _hushGhostView;
}
@property (copy, nonatomic) id provider;
@property (weak, nonatomic) UIView * hushGhostView;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (id)hushGhostFor:(id)p0;
- (id)contextMenuInteraction:(id)p0 previewForHighlightingMenuWithConfiguration:(id)p1;
- (id)contextMenuInteraction:(id)p0 previewForDismissingMenuWithConfiguration:(id)p1;
- (void)contextMenuInteraction:(id)p0 willEndForConfiguration:(id)p1 animator:(id)p2;
- (id)contextMenuInteraction:(id)p0 configurationForMenuAtLocation:(CGPoint)p1;
- (id)provider;
- (void)setProvider:(id)p0;
- (id)hushGhostView;
- (void)setHushGhostView:(id)p0;
@end

@interface HushEntryButtonTarget : NSObject {
    __weak UITableViewCell * _cell;
}
@property (weak, nonatomic) UITableViewCell * cell;
- (void)hushDown;
- (void)hushUp;
- (void)hushCancel;
- (id)cell;
- (void)setCell:(id)p0;
+ (id)shared;
@end

@interface HushTabLongPressSettings : NSObject {
}
+ (id)actionMenu;
@end

@interface HushTabLPContextMenu : NSObject {
    __weak UIView * _hushGhostView;
}
@property (weak, nonatomic) UIView * hushGhostView;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (id)hushGhostFor:(id)p0;
- (id)contextMenuInteraction:(id)p0 previewForHighlightingMenuWithConfiguration:(id)p1;
- (id)contextMenuInteraction:(id)p0 previewForDismissingMenuWithConfiguration:(id)p1;
- (void)contextMenuInteraction:(id)p0 willEndForConfiguration:(id)p1 animator:(id)p2;
- (id)contextMenuInteraction:(id)p0 configurationForMenuAtLocation:(CGPoint)p1;
- (id)hushGhostView;
- (void)setHushGhostView:(id)p0;
+ (id)shared;
@end

@interface HushTabLPTap : NSObject {
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (BOOL)gestureRecognizer:(id)p0 shouldRecognizeSimultaneouslyWithGestureRecognizer:(id)p1;
- (void)dismissBlacklist;
- (void)onMineLongPress:(id)p0;
- (void)onLongPress:(id)p0;
+ (id)shared;
@end

@interface HushGlassBandView : UIImageView {
}
- (void)traitCollectionDidChange:(id)p0;
@end

@interface HushGlassSwitch : UIControl {
    UIImageView * _trackOff;
    UIImageView * _trackOn;
    UIImageView * _knob;
    CGSize _faceSize;
    CGPoint _touchStart;
    double _knobStartX;
    double _touchTime;
    BOOL _hushLogged;
    BOOL _on;
    UIColor * _onTintColor;
}
@property (nonatomic, getter=isOn) BOOL on;
@property (strong, nonatomic) UIColor * onTintColor;
- (id)initWithFrame:(CGRect)p0;
- (CGSize)intrinsicContentSize;
- (CGSize)sizeThatFits:(CGSize)p0;
- (void)layoutSubviews;
- (double)hushKnobXForState:(BOOL)p0;
- (void)hushRebuildFaces;
- (void)setOnTintColor:(id)p0;
- (void)setOn:(BOOL)p0;
- (void)setOn:(BOOL)p0 animated:(BOOL)p1;
- (void)hushApplyStateAnimated:(BOOL)p0;
- (void)touchesBegan:(id)p0 withEvent:(id)p1;
- (void)touchesMoved:(id)p0 withEvent:(id)p1;
- (void)touchesEnded:(id)p0 withEvent:(id)p1;
- (void)touchesCancelled:(id)p0 withEvent:(id)p1;
- (void)traitCollectionDidChange:(id)p0;
- (id)accessibilityValue;
- (void)setEnabled:(BOOL)p0;
- (BOOL)isOn;
- (id)onTintColor;
@end

@interface HushIconChoice : UIControl {
    long long _style;
}
@property (nonatomic) long long style;
- (long long)style;
- (void)setStyle:(long long)p0;
+ (id)choiceWithStyle:(long long)p0 selected:(BOOL)p1;
@end

@interface HushIconPicker : NSObject {
}
+ (void)presentFrom:(id)p0;
+ (void)onPick:(id)p0;
+ (void)onCancel:(id)p0;
+ (void)dismissHostOf:(id)p0;
@end

@interface HushModuleDetailController : UITableViewController {
    NSString * _moduleTitle;
    NSArray * _sections;
    NSString * _moduleFooter;
}
@property (copy, nonatomic) NSArray * sections;
@property (copy, readonly, nonatomic) NSString * moduleTitle;
@property (copy, readonly, nonatomic) NSString * moduleFooter;
- (id)initWithTitle:(id)p0 sections:(id)p1 footer:(id)p2;
- (void)viewDidLoad;
- (void)dealloc;
- (void)hushActivationDidChange;
- (void)hushRebuildSectionItems;
- (void)viewWillAppear:(BOOL)p0;
- (void)dismissViewControllerAnimated:(BOOL)p0 completion:(id)p1;
- (long long)numberOfSectionsInTableView:(id)p0;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 titleForHeaderInSection:(long long)p1;
- (id)tableView:(id)p0 titleForFooterInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)hushConfirmLegacyAutoImportToggle:(id)p0 section:(long long)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (void)hushRefreshFooterForSection:(long long)p0;
- (id)hushAccessoryWithText:(id)p0 style:(id)p1;
- (id)moduleTitle;
- (id)sections;
- (void)setSections:(id)p0;
- (id)moduleFooter;
@end

@interface HushSwitchItem : NSObject {
    NSString * _key;
    NSString * _title;
    NSString * _subtitle;
    NSString * _icon;
    long long _effect;
    long long _rowType;
    BOOL _keybound;
}
@property (copy, nonatomic) NSString * key;
@property (copy, nonatomic) NSString * title;
@property (copy, nonatomic) NSString * subtitle;
@property (copy, nonatomic) NSString * icon;
@property (nonatomic) long long effect;
@property (nonatomic) long long rowType;
@property (nonatomic) BOOL keybound;
- (id)key;
- (void)setKey:(id)p0;
- (id)title;
- (void)setTitle:(id)p0;
- (id)subtitle;
- (void)setSubtitle:(id)p0;
- (id)icon;
- (void)setIcon:(id)p0;
- (long long)effect;
- (void)setEffect:(long long)p0;
+ (id)key:(id)p0 title:(id)p1 subtitle:(id)p2;
+ (id)key:(id)p0 title:(id)p1 subtitle:(id)p2 effect:(long long)p3;
+ (id)key:(id)p0 title:(id)p1 subtitle:(id)p2 icon:(id)p3;
+ (id)key:(id)p0 title:(id)p1 subtitle:(id)p2 icon:(id)p3 effect:(long long)p4;
@end

@interface HushActionItem : NSObject {
    NSString * _title;
    NSString * _subtitle;
    NSString * _icon;
    NSString * _actionLabel;
    id _handler;
    id _menuBuilder;
}
@property (copy, nonatomic) NSString * title;
@property (copy, nonatomic) NSString * subtitle;
@property (copy, nonatomic) NSString * icon;
@property (copy, nonatomic) NSString * actionLabel;
@property (copy, nonatomic) id handler;
@property (copy, nonatomic) id menuBuilder;
- (id)title;
- (void)setTitle:(id)p0;
- (id)subtitle;
- (void)setSubtitle:(id)p0;
- (id)icon;
- (void)setIcon:(id)p0;
- (id)actionLabel;
- (void)setActionLabel:(id)p0;
- (id)handler;
- (void)setHandler:(id)p0;
- (id)menuBuilder;
- (void)setMenuBuilder:(id)p0;
+ (id)title:(id)p0 subtitle:(id)p1 actionLabel:(id)p2 handler:(id)p3;
+ (id)title:(id)p0 subtitle:(id)p1 icon:(id)p2 actionLabel:(id)p3 handler:(id)p4;
+ (id)title:(id)p0 subtitle:(id)p1 icon:(id)p2 actionLabel:(id)p3 menuBuilder:(id)p4;
@end

@interface HushSwitchCell : UITableViewCell {
    UISwitch * _sw;
    id _onToggle;
}
@property (strong, nonatomic) UISwitch * sw;
@property (copy, nonatomic) id onToggle;
- (id)initWithStyle:(long long)p0 reuseIdentifier:(id)p1;
- (void)configureTitle:(id)p0 subtitle:(id)p1 icon:(id)p2 effect:(long long)p3 on:(BOOL)p4;
- (void)configureActionTitle:(id)p0 subtitle:(id)p1 icon:(id)p2 effect:(long long)p3;
- (void)hushConfigureTitle:(id)p0 subtitle:(id)p1 icon:(id)p2 effect:(long long)p3 on:(BOOL)p4 showSwitch:(BOOL)p5;
- (void)switchChanged;
- (id)sw;
- (void)setSw:(id)p0;
- (id)onToggle;
- (void)setOnToggle:(id)p0;
@end

@interface HushModuleSection : NSObject {
    NSString * _title;
    NSString * _icon;
    NSString * _subtitle;
    NSArray * _items;
}
@property (copy, nonatomic) NSString * title;
@property (copy, nonatomic) NSString * icon;
@property (copy, nonatomic) NSString * subtitle;
@property (strong, nonatomic) NSArray * items;
- (id)title;
- (void)setTitle:(id)p0;
- (id)icon;
- (void)setIcon:(id)p0;
- (id)subtitle;
- (void)setSubtitle:(id)p0;
- (id)items;
- (void)setItems:(id)p0;
+ (id)title:(id)p0 icon:(id)p1 subtitle:(id)p2 items:(id)p3;
@end

@interface HushModuleEntry : NSObject {
    NSString * _title;
    NSString * _icon;
    NSString * _subtitle;
    NSString * _footer;
    NSArray * _sections;
    NSArray * _items;
}
@property (copy, nonatomic) NSString * title;
@property (copy, nonatomic) NSString * icon;
@property (copy, nonatomic) NSString * subtitle;
@property (copy, nonatomic) NSString * footer;
@property (strong, nonatomic) NSArray * sections;
@property (strong, nonatomic) NSArray * items;
- (id)title;
- (void)setTitle:(id)p0;
- (id)icon;
- (void)setIcon:(id)p0;
- (id)subtitle;
- (void)setSubtitle:(id)p0;
- (id)footer;
- (void)setFooter:(id)p0;
- (id)sections;
- (void)setSections:(id)p0;
- (id)items;
- (void)setItems:(id)p0;
@end

@interface HushAuthorFooterView : UITableViewHeaderFooterView {
    UITextView * _tv;
    NSLayoutConstraint * _lead;
    NSLayoutConstraint * _trail;
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (id)initWithReuseIdentifier:(id)p0;
- (void)configureText:(id)p0 inset:(double)p1 tint:(id)p2;
- (BOOL)textView:(id)p0 shouldInteractWithURL:(id)p1 inRange:(NSRange)p2 interaction:(long long)p3;
@end

NS_ASSUME_NONNULL_END
