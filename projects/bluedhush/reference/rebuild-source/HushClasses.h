// HushClasses.h — 82 个 Hush 自有类的接口桩（由 classes.json 生成）
// 核心类（HushConfig/HushPatch/HushLogger/HushLicense/HushFloatBall/
// HushSettingsPanel）手写实现，不在此列。方法体在 HushClasses.m 里是空桩。
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreLocation/CoreLocation.h>
#import <MapKit/MapKit.h>
#import <Photos/Photos.h>
#import <AVFoundation/AVFoundation.h>
#import <QuartzCore/QuartzCore.h>

NS_ASSUME_NONNULL_BEGIN

typedef struct { BOOL success; BOOL hasExact; BOOL approximate; BOOL fromHost; BOOL nearSelf; double lat; double lng; double km; double startLat; double startLng; } HushCtx;
@class HushGlassView;

@interface HushAUTCapsule : UIView {
    UILabel * _capText;
    UIImageView * _capIcon;
}
@property (strong, nonatomic) UILabel * capText;
@property (strong, nonatomic) UIImageView * capIcon;
- (id)initWithFrame:(CGRect)p0;
- (void)layoutSubviews;
- (CGSize)hushCapsuleSize;
@end

@interface HushRiskCell : UITableViewCell {
    UILabel * _name;
    UILabel * _source;
    UILabel * _time;
}
@property (strong, nonatomic) UILabel * name;
@property (strong, nonatomic) UILabel * source;
@property (strong, nonatomic) UILabel * time;
- (id)initWithStyle:(long long)p0 reuseIdentifier:(id)p1;
- (void)layoutSubviews;
@end

@interface HushRiskListController : UIViewController {
    UIView * _cardView;
    UITableView * _table;
    UILabel * _countLabel;
    NSMutableArray * _items;
}
@property (strong, nonatomic) UIView * cardView;
@property (strong, nonatomic) UITableView * table;
@property (strong, nonatomic) UILabel * countLabel;
@property (strong, nonatomic) NSMutableArray * items;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)reload;
- (void)dimTapped;
- (void)viewWillAppear:(BOOL)p0;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 trailingSwipeActionsConfigurationForRowAtIndexPath:(id)p1;
@end

@interface HushBackupPickBridge : NSObject {
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)documentPicker:(id)p0 didPickDocumentsAtURLs:(id)p1;
- (void)documentPickerWasCancelled:(id)p0;
@end

@interface HushRecallTapDelegate : NSObject {
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (BOOL)gestureRecognizerShouldBegin:(id)p0;
@end

@interface HushRecallTapTarget : NSObject {
}
- (void)onTap:(id)p0;
+ (id)shared;
@end

@interface HushGalSection : NSObject {
    NSString * _sid;
    NSString * _name;
    NSArray * _files;
    double _latest;
}
@property (copy, nonatomic) NSString * sid;
@property (copy, nonatomic) NSString * name;
@property (strong, nonatomic) NSArray * files;
@property (nonatomic) double latest;
@end

@interface HushGalPreviewSource : NSObject {
    NSArray * _files;
}
@property (strong, nonatomic) NSArray * files;
- (long long)numberOfPreviewItemsInPreviewController:(id)p0;
- (id)previewController:(id)p0 previewItemAtIndex:(long long)p1;
@end

@interface HushGalPreviewPageVC : UIViewController {
    UIImageView * _iv;
    BOOL _isVideo;
    AVPlayer * _player;
    AVPlayerLayer * _playerLayer;
    UILabel * _playBadge;
    NSString * _path;
    long long _index;
    id _mediaMenuProvider;
}
@property (copy, nonatomic) NSString * path;
@property (nonatomic) long long index;
@property (copy, nonatomic) id mediaMenuProvider;
- (void)viewDidLoad;
- (void)setupVideoPage;
- (void)viewDidLayoutSubviews;
- (void)hushAttachMediaMenu;
- (void)viewDidAppear:(BOOL)p0;
- (void)viewWillDisappear:(BOOL)p0;
- (void)toggleVideoPlay;
- (void)videoDidPlayToEnd;
- (void)dealloc;
@end

@interface HushGalPreviewVC : UIViewController {
    UIPageViewController * _pager;
    UILabel * _savedAt;
    CGRect _mediaFrame;
    UIView * _card;
    NSArray * _files;
    long long _index;
    id _mediaDeleted;
}
@property (copy, nonatomic) NSArray * files;
@property (nonatomic) long long index;
@property (copy, nonatomic) id mediaDeleted;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (id)init;
- (void)viewDidLoad;
- (void)viewWillAppear:(BOOL)p0;
- (void)viewDidAppear:(BOOL)p0;
- (void)viewDidLayoutSubviews;
- (id)pageAtIndex:(long long)p0;
- (id)previewMediaMenuForPath:(id)p0;
- (id)pageViewController:(id)p0 viewControllerBeforeViewController:(id)p1;
- (id)pageViewController:(id)p0 viewControllerAfterViewController:(id)p1;
- (void)pageViewController:(id)p0 didFinishAnimating:(BOOL)p1 previousViewControllers:(id)p2 transitionCompleted:(BOOL)p3;
- (void)refreshSavedAtLabel;
- (void)closeTapped;
@end

@interface HushGalCell : UICollectionViewCell {
    UIImageView * _thumb;
    UIImageView * _playBadge;
    UILabel * _flashTag;
}
@property (strong, nonatomic) UIImageView * thumb;
@property (strong, nonatomic) UIImageView * playBadge;
@property (strong, nonatomic) UILabel * flashTag;
- (id)initWithFrame:(CGRect)p0;
@end

@interface HushGalHeaderView : UICollectionReusableView {
    UILabel * _name;
    UIButton * _home;
    UILabel * _count;
}
@property (strong, nonatomic) UILabel * name;
@property (strong, nonatomic) UIButton * home;
@property (strong, nonatomic) UILabel * count;
- (id)initWithFrame:(CGRect)p0;
@end

@interface HushGalController : UIViewController {
    BOOL _progressActive;
    BOOL _hushGalSkipThrottle;
    BOOL _reloadPending;
    NSString * _onlySid;
    UIView * _cardView;
    NSArray * _allSections;
    NSArray * _shown;
    UICollectionView * _grid;
    UITextField * _searchField;
    UIButton * _filterBtn;
    UIButton * _sortBtn;
    UIView * _mediaTabBar;
    UIView * _mediaTabPill;
    UIButton * _mediaTabPhotoButton;
    UIButton * _mediaTabVideoButton;
    long long _mediaTabIndex;
    UILabel * _emptyLabel;
    UILabel * _progressLabel;
    NSArray * _hushGalScanCache;
    UIButton * _closeButton;
    UILabel * _titleInfoLabel;
    HushGalPreviewSource * _previewSource;
}
@property (copy, nonatomic) NSString * onlySid;
@property (strong, nonatomic) UIView * cardView;
@property (strong, nonatomic) NSArray * allSections;
@property (strong, nonatomic) NSArray * shown;
@property (strong, nonatomic) UICollectionView * grid;
@property (strong, nonatomic) UITextField * searchField;
@property (strong, nonatomic) UIButton * filterBtn;
@property (strong, nonatomic) UIButton * sortBtn;
@property (strong, nonatomic) UIView * mediaTabBar;
@property (strong, nonatomic) UIView * mediaTabPill;
@property (strong, nonatomic) UIButton * mediaTabPhotoButton;
@property (strong, nonatomic) UIButton * mediaTabVideoButton;
@property (nonatomic) long long mediaTabIndex;
@property (strong, nonatomic) UILabel * emptyLabel;
@property (strong, nonatomic) UILabel * progressLabel;
@property (nonatomic) BOOL progressActive;
@property (strong, nonatomic) NSArray * hushGalScanCache;
@property (nonatomic) BOOL hushGalSkipThrottle;
@property (strong, nonatomic) UIButton * closeButton;
@property (strong, nonatomic) UILabel * titleInfoLabel;
@property (strong, nonatomic) HushGalPreviewSource * previewSource;
@property (nonatomic) BOOL reloadPending;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)viewDidAppear:(BOOL)p0;
- (void)viewWillAppear:(BOOL)p0;
- (void)hushgalDataUpdated;
- (void)hushgalProgress:(id)p0;
- (void)refreshStatusLine;
- (void)closeSelf;
- (id)hushGalMediaTabButton:(id)p0 index:(long long)p1;
- (void)hushGalSyncMediaTabLayout:(BOOL)p0;
- (void)hushGalMediaTabTapped:(id)p0;
- (void)reload;
- (unsigned long long)totalFiles;
- (void)refreshFilterTint;
- (id)hushGalSortMenu;
- (void)hushgalSetSortNewest:(BOOL)p0;
- (id)hushGalFilterMenu;
- (void)hushgalSetFilter:(id)p0 on:(BOOL)p1;
- (void)hushgalSnapSaved:(id)p0;
- (BOOL)textFieldShouldReturn:(id)p0;
- (void)locate;
- (long long)numberOfSectionsInCollectionView:(id)p0;
- (long long)collectionView:(id)p0 numberOfItemsInSection:(long long)p1;
- (CGSize)collectionView:(id)p0 layout:(id)p1 sizeForItemAtIndexPath:(id)p2;
- (id)collectionView:(id)p0 viewForSupplementaryElementOfKind:(id)p1 atIndexPath:(id)p2;
- (id)collectionView:(id)p0 cellForItemAtIndexPath:(id)p1;
- (void)collectionView:(id)p0 didSelectItemAtIndexPath:(id)p1;
- (void)openHome:(id)p0;
- (void)hushGalAttachCellMenu:(id)p0;
- (id)hushGalMediaMenuForPath:(id)p0;
- (BOOL)gestureRecognizerShouldBegin:(id)p0;
- (id)contextMenuInteraction:(id)p0 configurationForMenuAtLocation:(CGPoint)p1;
- (void)toggleUnwantedAtSection:(long long)p0;
- (void)dealloc;
@end

@interface HushGalTap : NSObject {
}
+ (void)ballTapped:(id)p0;
+ (void)ballPanned:(id)p0;
+ (void)tabTapped:(id)p0;
@end

@interface HushGalZipPickBridge : NSObject {
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)documentPicker:(id)p0 didPickDocumentsAtURLs:(id)p1;
- (void)documentPickerWasCancelled:(id)p0;
@end

@interface HushVLocPlainLocation : CLLocation {
    CLLocationCoordinate2D _hushPlainCoord;
}
@property (nonatomic) CLLocationCoordinate2D hushPlainCoord;
- (CLLocationCoordinate2D)coordinate;
@end

@interface HushWindowHelper : NSObject {
}
+ (void)hushTrackCancelTapped:(id)p0;
+ (void)hushMapLocatePillTapped:(id)p0;
+ (void)hushTrackButtonTapped:(id)p0;
+ (void)hushTrackButtonLongPressed:(id)p0;
@end

@interface HushTrackMarkerView : MKMarkerAnnotationView {
    UILabel * _hushCaption;
}
@property (strong, nonatomic) UILabel * hushCaption;
- (void)layoutSubviews;
@end

@interface HushTrackMapCardVC : UIViewController {
    MKMapView * _map;
    MKPointAnnotation * _anno;
    UILabel * _chipLabel;
    BOOL _aimed;
    NSString * _uid;
    double _lat;
    double _lng;
    HushCtx _ctx;
}
@property (copy, nonatomic) NSString * uid;
@property (nonatomic) HushCtx ctx;
@property (nonatomic) double lat;
@property (nonatomic) double lng;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (id)hushChipText;
- (void)hushClose:(id)p0;
- (void)hushLocateHere:(id)p0;
- (void)hushOpenBigMap:(id)p0;
- (void)hushRedo:(id)p0;
- (id)mapView:(id)p0 viewForAnnotation:(id)p1;
- (void)viewDidAppear:(BOOL)p0;
@end

@interface HushLocGestureTarget : NSObject {
}
+ (void)hushLocTap:(id)p0;
+ (void)hushLocDoubleTap:(id)p0;
+ (void)hushLocLongPress:(id)p0;
@end

@interface HushLocationHistoryController : UITableViewController {
    long long _mode;
}
- (id)initWithMode:(long long)p0;
- (BOOL)hushIsFavorites;
- (id)hushKey;
- (void)viewDidLoad;
- (id)hushItems;
- (void)hushSaveItems:(id)p0;
- (void)hushReload;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 trailingSwipeActionsConfigurationForRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 leadingSwipeActionsConfigurationForRowAtIndexPath:(id)p1;
- (void)hushEditNoteAtIndex:(long long)p0;
- (void)actClearAll;
@end

@interface HushLocationPickerController : UIViewController {
    MKMapView * _map;
    MKPointAnnotation * _pickAnno;
    UIImageView * _centerPin;
    BOOL _didInitialAim;
    BOOL _everAppeared;
    CLLocationCoordinate2D _lastAimCoord;
    BOOL _hasAimCoord;
    UIView * _infoCard;
    UILabel * _coordLabel;
    UILabel * _altitudeLabel;
    UILabel * _addrLabel;
    UISearchBar * _searchBar;
    UISegmentedControl * _actionControl;
    UISwitch * _locationSwitch;
    UISwitch * _altitudeSwitch;
    UIButton * _confirmButton;
    MKUserTrackingButton * _trackingButton;
    UIButton * _mapTypeButton;
    UITableView * _resultTable;
    NSLayoutConstraint * _resultHeight;
    NSArray * _results;
    MKLocalSearch * _search;
    int _searchToken;
    BOOL _suppressSearch;
    NSString * _centerAddr;
    int _addrToken;
    BOOL _confirming;
    BOOL _userTouched;
    NSString * _nameHint;
    CLLocationCoordinate2D _nameHintCoord;
    CLLocationManager * _authAsker;
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)moveTo:(CLLocationCoordinate2D)p0 spanMeters:(double)p1 animated:(BOOL)p2;
- (CLLocationCoordinate2D)hushLocEffectiveCoord;
- (void)hushLocPlacePickAt:(CLLocationCoordinate2D)p0;
- (void)hushLocAdoptTarget:(CLLocationCoordinate2D)p0 name:(id)p1;
- (void)hushLocClearPick;
- (void)hushLocPinLift:(BOOL)p0;
- (id)mapView:(id)p0 viewForAnnotation:(id)p1;
- (void)mapView:(id)p0 didAddAnnotationViews:(id)p1;
- (void)refreshCenter:(BOOL)p0;
- (void)mapView:(id)p0 regionDidChangeAnimated:(BOOL)p1;
- (void)dropNameHintIfFar;
- (void)searchBar:(id)p0 textDidChange:(id)p1;
- (void)searchBarSearchButtonClicked:(id)p0;
- (void)searchBarCancelButtonClicked:(id)p0;
- (void)clearSearchResults;
- (void)runSearch:(id)p0;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (BOOL)hushLocCurrentTargetLat:(double *)p0 lng:(double *)p1;
- (void)hushLocInitialAim;
- (void)hushLocRecenterCheck;
- (void)hushLocAimIfPossible;
- (void)hushLocScheduleRecenter:(int)p0;
- (void)viewDidAppear:(BOOL)p0;
- (void)mapView:(id)p0 regionWillChangeAnimated:(BOOL)p1;
- (BOOL)hushLocRegionChangeIsUserDriven:(id)p0 animated:(BOOL)p1;
- (void)viewDidDisappear:(BOOL)p0;
- (void)dealloc;
- (void)hushLocCheckLocationAuthorization;
- (id)hushLocSwitchLabelWithText:(id)p0 icon:(id)p1;
- (id)hushLocSwitchItemWithIcon:(id)p0 title:(id)p1 control:(id)p2;
- (void)hushLocSwitchChanged:(id)p0;
- (void)hushLocMapLongPress:(id)p0;
- (void)hushLocActionSegment:(id)p0;
- (void)hushLocToggleMapType:(id)p0;
- (void)actInputAltitude;
- (void)actHistory;
- (void)hushLocHistoryPicked:(id)p0;
- (void)actClose;
- (void)actInputCoord;
- (void)hushLocAlert:(id)p0 msg:(id)p1;
- (void)actAddFav;
- (void)actFavListPage;
- (void)actConfirm;
@end

@interface HushNAStripView : UIView {
    NSArray * _urls;
    UIScrollView * _scrollView;
}
@property (copy, nonatomic) NSArray * urls;
@property (strong, nonatomic) UIScrollView * scrollView;
- (id)initWithFrame:(CGRect)p0;
- (void)configureWithURLs:(id)p0;
- (void)bdh_albumImageTapped:(id)p0;
@end

@interface HushNAViewer : UIViewController {
    BOOL _interactiveDismissInProgress;
    NSArray * _imageURLs;
    long long _initialIndex;
    UIScrollView * _pagingScrollView;
    UILabel * _pageLabel;
    UIButton * _closeButton;
    UIPanGestureRecognizer * _dismissPanGesture;
    NSMutableSet * _loadedHighResolutionIndexes;
}
@property (copy, nonatomic) NSArray * imageURLs;
@property (nonatomic) long long initialIndex;
@property (strong, nonatomic) UIScrollView * pagingScrollView;
@property (strong, nonatomic) UILabel * pageLabel;
@property (strong, nonatomic) UIButton * closeButton;
@property (strong, nonatomic) UIPanGestureRecognizer * dismissPanGesture;
@property (strong, nonatomic) NSMutableSet * loadedHighResolutionIndexes;
@property (nonatomic) BOOL interactiveDismissInProgress;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (id)initWithURLs:(id)p0 index:(long long)p1;
- (void)viewDidLoad;
- (void)bdh_buildPages;
- (id)bdh_zoomScrollViewForIndex:(long long)p0;
- (id)bdh_currentZoomScrollView;
- (void)bdh_loadHighResolutionPage:(long long)p0;
- (void)bdh_updatePage;
- (void)bdh_close;
- (void)scrollViewDidEndDecelerating:(id)p0;
- (id)viewForZoomingInScrollView:(id)p0;
- (void)scrollViewDidZoom:(id)p0;
- (void)scrollViewDidEndZooming:(id)p0 withView:(id)p1 atScale:(double)p2;
- (BOOL)gestureRecognizerShouldBegin:(id)p0;
- (BOOL)gestureRecognizer:(id)p0 shouldRecognizeSimultaneouslyWithGestureRecognizer:(id)p1;
- (void)bdh_handleDismissPan:(id)p0;
@end

@interface HushNMCardView : UIView {
    NSMutableArray * _photos;
    NSArray * _builtPhotos;
    UILabel * _badge;
    UIView * _chipBox;
    UIView * _chipDot;
    UILabel * _chip;
    UIView * _bar;
    NSMutableArray * _buttons;
    NSArray * _builtLabels;
    NSString * _uid;
    NSArray * _photoURLs;
    NSArray * _labels;
    long long _markIndex;
    NSString * _chipText;
}
@property (copy, nonatomic) NSString * uid;
@property (copy, nonatomic) NSArray * photoURLs;
@property (copy, nonatomic) NSArray * labels;
@property (nonatomic) long long markIndex;
@property (copy, nonatomic) NSString * chipText;
- (id)initWithFrame:(CGRect)p0;
- (void)hushEnsurePhotos;
- (void)hushEnsureButtons;
- (void)hushApplySelection;
- (void)hushPhotoTap:(id)p0;
- (void)hushMarkTap:(id)p0;
- (void)hushLayoutWidth:(double)p0;
@end

@interface HushNMWeakTableBox : NSObject {
    __weak UITableView * _table;
}
@property (weak, nonatomic) UITableView * table;
@end

@interface HushNMDeckPage : UIView {
    NSMutableArray * _tiles;
    NSMutableArray * _thumbs;
    NSArray * _photosBuilt;
    UIView * _badgeBox;
    UILabel * _badge;
    UIView * _chipBox;
    UIView * _chipDot;
    UILabel * _chip;
    UIView * _bar;
    NSMutableArray * _buttons;
    UIView * _card;
    HushGlassView * _cardBlur;
    HushGlassView * _infoBlur;
    UIImageView * _avatar;
    UILabel * _nick;
    UILabel * _online;
    UILabel * _sub;
    UILabel * _dist;
    UILabel * _sig;
    NSString * _avatarBuilt;
    UIView * _infoCard;
    NSMutableArray * _infoRowViews;
    NSMutableArray * _infoActionButtons;
    NSArray * _infoRows;
    BOOL _intelMode;
    BOOL _modeAnimating;
    NSString * _infoSig;
    UIImageView * _vipView;
    NSMutableArray * _chips;
    NSMutableArray * _tagChips;
    NSDictionary * _snap;
    double _bottomInset;
    NSString * _snapSig;
}
@property (copy, nonatomic) NSDictionary * snap;
@property (nonatomic) double bottomInset;
@property (copy, nonatomic) NSString * snapSig;
- (id)initWithFrame:(CGRect)p0;
- (id)label:(double)p0 weight:(double)p1 inView:(id)p2 color:(id)p3;
- (void)photoTap:(id)p0;
- (void)markTap:(id)p0;
- (void)cardTap:(id)p0;
- (void)applySelection;
- (id)hushBuildIntelRows;
- (id)hushIntelColorFor:(id)p0;
- (void)hushApplyIntelRows;
- (void)hushRefreshIntel;
- (void)hushApplyProfileExtras;
- (double)hushFlowChips:(id)p0 y:(double)p1 cw:(double)p2 maxRows:(long long)p3;
- (long long)hushChipRowCountForWidth:(double)p0;
- (void)intelActionTap:(id)p0;
- (void)layoutSubviews;
- (void)hushBadgeTapped:(id)p0;
- (void)hushApplyModeAnimated:(BOOL)p0;
- (void)hushShowPhotosMode;
- (void)layoutCard;
@end

@interface HushNMDeckController : UIViewController {
    BOOL _embedded;
    BOOL _navBarWasHidden;
}
@property (nonatomic) BOOL embedded;
@property (nonatomic) BOOL navBarWasHidden;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)pullRefresh:(id)p0;
- (void)hushEnsureChips;
- (void)applyFilterChipStyle;
- (void)hushEnsurePhotosForVisibleCard;
- (void)hushRefreshAllIntel;
- (void)hushKeepOnTop;
- (void)filterChipTap:(id)p0;
- (void)hushResetPages;
- (void)hushRefreshWindow;
- (void)dismissSelf;
- (void)viewDidLayoutSubviews;
- (void)scrollViewDidScroll:(id)p0;
- (void)scrollViewDidEndDecelerating:(id)p0;
- (BOOL)gestureRecognizerShouldBegin:(id)p0;
@end

@interface HushNMPhotoViewer : UIViewController {
    UIScrollView * _pager;
    NSMutableArray * _pages;
    UIImageView * _backdrop;
    UIVisualEffectView * _blur;
    CAGradientLayer * _veil;
    UIScrollView * _strip;
    NSMutableArray * _thumbBoxes;
    NSMutableArray * _thumbImgs;
    long long _cur;
    NSArray * _urls;
    long long _index;
}
@property (copy, nonatomic) NSArray * urls;
@property (nonatomic) long long index;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)viewDidLayoutSubviews;
- (void)p_layoutThumbs;
- (void)p_updateBackdrop;
- (void)p_thumb:(id)p0;
- (void)scrollViewDidEndDecelerating:(id)p0;
- (void)scrollViewDidEndScrollingAnimation:(id)p0;
- (void)p_tap:(id)p0;
- (BOOL)gestureRecognizerShouldBegin:(id)p0;
- (void)p_pan:(id)p0;
@end

@interface HushQPBarView : UIView {
    UIScrollView * _scroll;
    UIStackView * _stack;
}
@property (strong, nonatomic) UIScrollView * scroll;
@property (strong, nonatomic) UIStackView * stack;
- (id)initWithFrame:(CGRect)p0;
@end

@interface HushQuickPhraseUI : NSObject {
    UIButton * _giftButton;
    id _keyBoard;
    UIViewController * _hostVC;
    UITableView * _insetTable;
    UIImage * _ourIcon;
    UIImage * _savedImage;
    UIImage * _savedBgImage;
    HushQPBarView * _bar;
    NSArray * _lastPhrases;
    BOOL _wantShow;
    double _insetExtra;
    CGRect _lastKbFrame;
    BOOL _editing;
    long long _editIndex;
    UITextField * _editField;
    BOOL _holdsInlineGate;
}
- (void)adoptGiftButton:(id)p0 keyboard:(id)p1;
- (void)refreshGiftButton:(id)p0;
- (void)applyIconToGiftButton:(id)p0;
- (void)restoreGiftButtonIfNeeded;
- (id)currentTable;
- (void)setInsetExtra:(double)p0;
- (void)refreshBarInVC:(id)p0 top:(double)p1 duration:(double)p2;
- (void)hideBar;
- (void)keyboardFrame:(CGRect)p0 duration:(double)p1 inVC:(id)p2;
- (void)toggleWithKeyboard:(id)p0 inVC:(id)p1;
- (void)rebuildChips;
- (id)chipWithTitle:(id)p0 index:(unsigned long long)p1;
- (id)addChip;
- (void)chipTapped:(id)p0;
- (void)dismissChatKeyboard;
- (void)beginInlineEdit:(long long)p0;
- (void)exitInlineEdit;
- (id)editorButton:(id)p0 sel:(SEL)p1 bold:(BOOL)p2 red:(BOOL)p3;
- (void)addInlineEditorToStack;
- (void)editorDone:(id)p0;
- (void)editorSaveTapped:(id)p0;
- (void)editorCancelTapped:(id)p0;
- (void)editorDeleteTapped:(id)p0;
- (void)addChipTapped:(id)p0;
- (void)chipLongPressed:(id)p0;
+ (id)shared;
@end

@interface HushRiskSectionHeadView : UITableViewHeaderFooterView {
    UILabel * _label;
    double _insetX;
}
- (id)initWithReuseIdentifier:(id)p0;
- (void)hushSetTitle:(id)p0;
- (void)layoutSubviews;
@end

@interface HushRiskReportController : UIViewController {
    NSArray * _sections;
    UIView * _cardView;
    UITableView * _table;
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)viewWillAppear:(BOOL)p0;
- (void)viewDidLayoutSubviews;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (void)hushRefresh;
- (void)hushClose;
- (long long)numberOfSectionsInTableView:(id)p0;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)hushSectionTitle:(long long)p0;
- (id)tableView:(id)p0 titleForHeaderInSection:(long long)p1;
- (double)tableView:(id)p0 heightForHeaderInSection:(long long)p1;
- (id)tableView:(id)p0 viewForHeaderInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
@end

@interface HushSpyCell : UITableViewCell {
    NSString * _uid;
    UIImageView * _avatar;
    UILabel * _name;
    UILabel * _detail;
    UILabel * _tagLabel;
}
@property (copy, nonatomic) NSString * uid;
@property (strong, nonatomic) UIImageView * avatar;
@property (strong, nonatomic) UILabel * name;
@property (strong, nonatomic) UILabel * detail;
@property (strong, nonatomic) UILabel * tagLabel;
- (id)initWithStyle:(long long)p0 reuseIdentifier:(id)p1;
- (void)layoutSubviews;
@end

@interface HushSpyListController : UIViewController {
    UIView * _cardView;
    UITableView * _table;
    UILabel * _countLabel;
    UILabel * _emptyLabel;
    NSMutableArray * _items;
}
@property (strong, nonatomic) UIView * cardView;
@property (strong, nonatomic) UITableView * table;
@property (strong, nonatomic) UILabel * countLabel;
@property (strong, nonatomic) UILabel * emptyLabel;
@property (strong, nonatomic) NSMutableArray * items;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)viewWillAppear:(BOOL)p0;
- (void)reload;
- (void)dimTapped;
- (void)clearTapped;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 trailingSwipeActionsConfigurationForRowAtIndexPath:(id)p1;
@end

@interface HushVisitClearLP : NSObject {
}
- (void)onDeleteRecordLongPress:(id)p0;
+ (id)shared;
@end

@interface HushStalkAvatarView : UIImageView {
    NSString * _hushURL;
}
@property (copy, nonatomic) NSString * hushURL;
@end

@interface HushStalkTargetCell : UITableViewCell {
    HushStalkAvatarView * _hushAvatar;
    UILabel * _hushName;
    UILabel * _hushLine2;
    UILabel * _hushLine3;
    UILabel * _hushCapsule;
    UIView * _hushSelfBadge;
}
@property (strong, nonatomic) HushStalkAvatarView * hushAvatar;
@property (strong, nonatomic) UILabel * hushName;
@property (strong, nonatomic) UILabel * hushLine2;
@property (strong, nonatomic) UILabel * hushLine3;
@property (strong, nonatomic) UILabel * hushCapsule;
@property (strong, nonatomic) UIView * hushSelfBadge;
- (id)initWithStyle:(long long)p0 reuseIdentifier:(id)p1;
- (void)layoutSubviews;
@end

@interface HushStalkMaintCell : UITableViewCell {
}
- (id)initWithStyle:(long long)p0 reuseIdentifier:(id)p1;
@end

@interface HushPrivacyNavController : UINavigationController {
}
- (id)popViewControllerAnimated:(BOOL)p0;
@end

@interface HushStalkListController : UIViewController {
    UITableView * _table;
    NSArray * _rows;
    NSString * _progressText;
    UILabel * _subLabel;
    UILabel * _countLabel;
    UIView * _card;
    BOOL _running;
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)dimTapped;
- (void)viewWillAppear:(BOOL)p0;
- (void)viewDidLoad;
- (void)closeTapped;
- (long long)numberOfSectionsInTableView:(id)p0;
- (double)tableView:(id)p0 heightForRowAtIndexPath:(id)p1;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 titleForHeaderInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 contextMenuConfigurationForRowAtIndexPath:(id)p1 point:(CGPoint)p2;
- (void)tableView:(id)p0 commitEditingStyle:(long long)p1 forRowAtIndexPath:(id)p2;
- (id)tableView:(id)p0 trailingSwipeActionsConfigurationForRowAtIndexPath:(id)p1;
- (void)toggleStealthForUid:(id)p0;
- (void)onRowLongPress:(id)p0;
- (void)openHomePageForUid:(id)p0;
- (id)purgeMenu;
- (void)openHostTracelessSettings;
- (void)reloadRows;
- (void)runAll;
+ (void)openList;
+ (id)nameColorMenu;
+ (void)exportData;
+ (id)importDataMenu;
+ (void)importFile:(id)p0;
@end

@interface HushStalkDetailController : UIViewController {
    UITableView * _table;
    NSString * _uid;
    NSString * _name;
    NSArray * _changes;
    NSArray * _snaps;
    long long _startIdx;
    long long _endIdx;
    BOOL _showAll;
    UIView * _card;
    UILabel * _subLabel;
}
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)dimTapped;
- (void)backTapped;
- (void)viewWillAppear:(BOOL)p0;
- (void)viewDidLoad;
- (void)refreshSubtitle;
- (void)reloadData;
- (void)clearChangeBadge;
- (long long)numberOfSectionsInTableView:(id)p0;
- (id)tableView:(id)p0 titleForHeaderInSection:(long long)p1;
- (id)tableView:(id)p0 titleForFooterInSection:(long long)p1;
- (id)changesSectionTitle;
- (id)latestChanges;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (double)tableView:(id)p0 heightForRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 contextMenuConfigurationForRowAtIndexPath:(id)p1 point:(CGPoint)p2;
- (void)stalkThis;
- (void)toggleStealth;
- (void)openHomePage;
- (void)showSnapshot:(id)p0;
- (void)doCompare;
- (void)addToList;
- (id)removeChoiceMenu;
- (void)alert:(id)p0 body:(id)p1;
+ (void)openDetailForUid:(id)p0 name:(id)p1 from:(id)p2;
@end

@interface HushNTEntryTap : NSObject {
}
+ (void)findTargetTapped:(id)p0;
+ (void)findTargetLongPressed:(id)p0;
+ (void)fanPaiTapped:(id)p0;
+ (void)skipToggleTapped:(id)p0;
@end

@interface HushNTFormController : UIViewController {
    BOOL _hushntGlassCard;
    NSString * _heading;
    NSString * _subheading;
    UIView * _formView;
    NSArray * _actions;
    UIView * _cardView;
    UIScrollView * _formScroll;
    __weak UIView * _hushntAnchorView;
    CGPoint _hushntAnchorWindowPoint;
}
@property (copy, nonatomic) NSString * heading;
@property (copy, nonatomic) NSString * subheading;
@property (strong, nonatomic) UIView * formView;
@property (strong, nonatomic) NSArray * actions;
@property (strong, nonatomic) UIView * cardView;
@property (strong, nonatomic) UIScrollView * formScroll;
@property (nonatomic) BOOL hushntGlassCard;
@property (weak, nonatomic) UIView * hushntAnchorView;
@property (nonatomic) CGPoint hushntAnchorWindowPoint;
- (id)init;
- (void)viewDidLoad;
- (void)hushntPinWrapWidth:(id)p0 width:(double)p1 raise:(double)p2;
- (void)viewWillAppear:(BOOL)p0;
- (void)viewDidAppear:(BOOL)p0;
- (void)hushntPopCardIfNeeded;
- (void)hushntDimTapped;
- (void)hushntKeyboard:(id)p0;
- (void)hushntRefreshFormHeight;
- (void)hushntAction:(id)p0;
- (void)dealloc;
@end

@interface HushNTCheckTap : NSObject {
}
+ (void)applyBox:(id)p0 on:(BOOL)p1;
+ (void)toggle:(id)p0;
@end

@interface HushNTFanPaiController : HushNTFormController {
    BOOL _rebuildingProfiles;
    NSMutableArray * _drafts;
    NSString * _activeId;
    UIStackView * _profilesStack;
    NSMutableDictionary * _inputs;
    NSMutableDictionary * _profileChecks;
    UIButton * _includeCheck;
    UIButton * _excludeCheck;
    UIButton * _noteCheck;
    UIButton * _noteExcludeCheck;
    UIButton * _hideVisitedCheck;
    UIButton * _shadowCheck;
    UIButton * _anchorCheck;
    UIButton * _hideMarkedCheck;
    UIButton * _chatCheck;
    UIButton * _unrepliedCheck;
    UIButton * _ignoredCheck;
    UIButton * _distCheck;
    UIButton * _distOnlineOnlyCheck;
    UIButton * _onlyOnlineCheck;
    UIButton * _sortCheck;
    UITextField * _excludeField;
    UITextField * _noteField;
    UITextField * _periodField;
    UISegmentedControl * _unitSeg;
    UILabel * _countLabel;
    UILabel * _distLabel;
    UISlider * _distMinSlider;
    UISlider * _distMaxSlider;
}
@property (strong, nonatomic) NSMutableArray * drafts;
@property (copy, nonatomic) NSString * activeId;
@property (strong, nonatomic) UIStackView * profilesStack;
@property (strong, nonatomic) NSMutableDictionary * inputs;
@property (strong, nonatomic) NSMutableDictionary * profileChecks;
@property (strong, nonatomic) UIButton * includeCheck;
@property (strong, nonatomic) UIButton * excludeCheck;
@property (strong, nonatomic) UIButton * noteCheck;
@property (strong, nonatomic) UIButton * noteExcludeCheck;
@property (strong, nonatomic) UIButton * hideVisitedCheck;
@property (strong, nonatomic) UIButton * shadowCheck;
@property (strong, nonatomic) UIButton * anchorCheck;
@property (strong, nonatomic) UIButton * hideMarkedCheck;
@property (strong, nonatomic) UIButton * chatCheck;
@property (strong, nonatomic) UIButton * unrepliedCheck;
@property (strong, nonatomic) UIButton * ignoredCheck;
@property (strong, nonatomic) UIButton * distCheck;
@property (strong, nonatomic) UIButton * distOnlineOnlyCheck;
@property (strong, nonatomic) UIButton * onlyOnlineCheck;
@property (strong, nonatomic) UIButton * sortCheck;
@property (strong, nonatomic) UITextField * excludeField;
@property (strong, nonatomic) UITextField * noteField;
@property (strong, nonatomic) UITextField * periodField;
@property (strong, nonatomic) UISegmentedControl * unitSeg;
@property (strong, nonatomic) UILabel * countLabel;
@property (strong, nonatomic) UILabel * distLabel;
@property (strong, nonatomic) UISlider * distMinSlider;
@property (strong, nonatomic) UISlider * distMaxSlider;
- (void)viewDidLoad;
- (BOOL)profileIdExists:(id)p0;
- (void)rebuildProfiles;
- (void)profileTapped:(id)p0;
- (void)profileLongPressed:(id)p0;
- (void)addProfile;
- (id)hideVisitedTitle;
- (void)unitChanged:(id)p0;
- (void)refreshCount;
- (void)distSliderChanged:(id)p0;
- (void)refreshDistanceLabel;
- (void)refreshOnlineOnlyEnabled;
- (void)clearVisited;
- (void)toggleSuspend;
- (void)applyRules;
@end

@interface HushNTFindTargetController : HushNTFormController {
    UITextField * _countField;
    UITextField * _timeField;
    UITextField * _intervalField;
    UIButton * _skipCheck;
    UIButton * _skipUserCheck;
    UIButton * _skipManualCheck;
    UIButton * _silentCheck;
    UIButton * _skipShadowCheck;
    UIButton * _onlineOnlyCheck;
    UISegmentedControl * _unitSeg;
    UILabel * _visitedLabel;
}
@property (strong, nonatomic) UITextField * countField;
@property (strong, nonatomic) UITextField * timeField;
@property (strong, nonatomic) UITextField * intervalField;
@property (strong, nonatomic) UIButton * skipCheck;
@property (strong, nonatomic) UIButton * skipUserCheck;
@property (strong, nonatomic) UIButton * skipManualCheck;
@property (strong, nonatomic) UIButton * silentCheck;
@property (strong, nonatomic) UIButton * skipShadowCheck;
@property (strong, nonatomic) UIButton * onlineOnlyCheck;
@property (strong, nonatomic) UISegmentedControl * unitSeg;
@property (strong, nonatomic) UILabel * visitedLabel;
- (void)viewDidLoad;
- (void)refreshVisitedLabel;
- (void)openSkipList;
- (void)start;
@end

@interface HushNTSkipListController : UIViewController {
    NSArray * _items;
    UITableView * _table;
    UILabel * _subLabel;
    UIButton * _ieButton;
    UIButton * _clearButton;
}
@property (strong, nonatomic) NSArray * items;
@property (strong, nonatomic) UITableView * table;
@property (strong, nonatomic) UILabel * subLabel;
@property (strong, nonatomic) UIButton * ieButton;
@property (strong, nonatomic) UIButton * clearButton;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)refreshSubLabel;
- (void)close;
- (void)viewWillAppear:(BOOL)p0;
- (void)clearTapped;
- (void)clearAllRun;
- (long long)numberOfSectionsInTableView:(id)p0;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 titleForHeaderInSection:(long long)p1;
- (double)tableView:(id)p0 heightForRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
@end

@interface HushaState : NSObject {
    BOOL _collapsed;
    BOOL _hasBase;
    BOOL _editingNote;
    BOOL _wantFocus;
    long long _noteEditIndex;
    NSString * _noteEditUid;
    UIEdgeInsets _baseInset;
}
@property (nonatomic) BOOL collapsed;
@property (nonatomic) UIEdgeInsets baseInset;
@property (nonatomic) BOOL hasBase;
@property (nonatomic) BOOL editingNote;
@property (nonatomic) BOOL wantFocus;
@property (nonatomic) long long noteEditIndex;
@property (copy, nonatomic) NSString * noteEditUid;
@end

@interface HushaPhotoViewer : UIViewController {
    UIScrollView * _pager;
    UILabel * _counter;
    NSArray * _urls;
    long long _index;
}
@property (copy, nonatomic) NSArray * urls;
@property (nonatomic) long long index;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)p_close;
- (void)p_loadHiResAt:(long long)p0;
- (void)scrollViewDidEndDecelerating:(id)p0;
@end

@interface HushVanCell : UITableViewCell {
    UIImageView * _avatar;
    UILabel * _name;
    UILabel * _time;
    UILabel * _state;
}
@property (strong, nonatomic) UIImageView * avatar;
@property (strong, nonatomic) UILabel * name;
@property (strong, nonatomic) UILabel * time;
@property (strong, nonatomic) UILabel * state;
- (id)initWithStyle:(long long)p0 reuseIdentifier:(id)p1;
- (void)layoutSubviews;
@end

@interface HushVanishedController : UIViewController {
    BOOL _probing;
    UIView * _cardView;
    UITableView * _table;
    NSMutableArray * _items;
    UILabel * _countLabel;
    UIButton * _probeBtn;
    UIButton * _clearBtn;
}
@property (strong, nonatomic) UIView * cardView;
@property (strong, nonatomic) UITableView * table;
@property (strong, nonatomic) NSMutableArray * items;
@property (strong, nonatomic) UILabel * countLabel;
@property (strong, nonatomic) UIButton * probeBtn;
@property (strong, nonatomic) UIButton * clearBtn;
@property (nonatomic) BOOL probing;
@property (readonly, atomic) unsigned long long hash;
@property (readonly, atomic) Class superclass;
@property (copy, readonly, atomic) NSString * description;
@property (copy, readonly, atomic) NSString * debugDescription;
- (void)viewDidLoad;
- (void)dimTapped;
- (void)viewWillAppear:(BOOL)p0;
- (void)actionTapped:(id)p0;
- (void)clearTapped;
- (void)refreshHeader;
- (void)setCountText:(id)p0;
- (void)viewWillDisappear:(BOOL)p0;
- (void)probeTapped;
- (void)runVerify;
- (long long)tableView:(id)p0 numberOfRowsInSection:(long long)p1;
- (id)tableView:(id)p0 cellForRowAtIndexPath:(id)p1;
- (void)tableView:(id)p0 didSelectRowAtIndexPath:(id)p1;
- (id)tableView:(id)p0 trailingSwipeActionsConfigurationForRowAtIndexPath:(id)p1;
@end

@interface HushVanTap : NSObject {
}
+ (void)vanishedTapped:(id)p0;
+ (void)galleryTapped:(id)p0;
@end

@interface HushHostStyle : NSObject {
    BOOL _valid;
    BOOL _hasArrow;
    BOOL _arrowViaAccessory;
    BOOL _positionKnown;
    BOOL _separatorStyleKnown;
    UIImage * _arrowImage;
    UIColor * _arrowTint;
    double _arrowRightGap;
    double _rowHeight;
    UIFont * _titleFont;
    UIColor * _titleColor;
    UIFont * _subtitleFont;
    UIColor * _subtitleColor;
    UIColor * _cellBackground;
    UIColor * _tableBackground;
    long long _separatorStyle;
    CGSize _arrowSize;
}
@property (nonatomic) BOOL valid;
@property (nonatomic) BOOL hasArrow;
@property (nonatomic) BOOL arrowViaAccessory;
@property (nonatomic) BOOL positionKnown;
@property (strong, nonatomic) UIImage * arrowImage;
@property (strong, nonatomic) UIColor * arrowTint;
@property (nonatomic) CGSize arrowSize;
@property (nonatomic) double arrowRightGap;
@property (nonatomic) double rowHeight;
@property (strong, nonatomic) UIFont * titleFont;
@property (strong, nonatomic) UIColor * titleColor;
@property (strong, nonatomic) UIFont * subtitleFont;
@property (strong, nonatomic) UIColor * subtitleColor;
@property (strong, nonatomic) UIColor * cellBackground;
@property (strong, nonatomic) UIColor * tableBackground;
@property (nonatomic) BOOL separatorStyleKnown;
@property (nonatomic) long long separatorStyle;
- (id)init;
- (void)applyToTable:(id)p0;
- (id)makeArrowView;
+ (id)sampleFromTable:(id)p0 vc:(id)p1;
+ (void)remember:(id)p0;
+ (id)current;
+ (id)tableOf:(id)p0;
@end

NS_ASSUME_NONNULL_END
