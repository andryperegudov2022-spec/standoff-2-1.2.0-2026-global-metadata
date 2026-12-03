#import "ViewController.h"
#import <QuartzCore/QuartzCore.h>
#import <mach/mach.h>
// Убрали неподдерживаемый <mach/mach_vm.h>

typedef struct { float x, y, z; } Vector3;
typedef struct { float m[4][4]; } Matrix4x4;

#define OFFSET_CAMERA_MAIN 0x0000000
#define OFFSET_CAMERA_VIEW 0x120
#define OFFSET_TRANSFORM_POS 0x38

@interface ViewController ()
@property (nonatomic, strong) CAShapeLayer *espLayer;
@property (nonatomic, assign) BOOL isRunning;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    
    self.espLayer = [CAShapeLayer layer];
    self.espLayer.frame = self.view.bounds;
    self.espLayer.strokeColor = [UIColor redColor].CGColor;
    self.espLayer.fillColor = [UIColor clearColor].CGColor;
    self.espLayer.lineWidth = 2.0;
    [self.view.layer addSublayer:self.espLayer];
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [self startCheat];
    });
}

- (void)startCheat {
    _isRunning = YES;
    [self runESPLoop];
}

- (uintptr_t)readPtr:(uintptr_t)addr {
    uintptr_t val = 0; 
    vm_size_t size = sizeof(val); // Используем стандартный vm_size_t
    if (_gameTask != 0) {
        // Используем классическую функцию vm_read_overwrite
        vm_read_overwrite(_gameTask, (vm_address_t)addr, size, (vm_address_t)&val, &size);
    }
    return val;
}

- (void)runESPLoop {
    while (_isRunning) {
        @autoreleasepool {
            UIBezierPath *path = [UIBezierPath bezierPath];
            
            CGFloat w = self.view.bounds.size.width;
            CGFloat h = self.view.bounds.size.height;
            
            [path moveToPoint:CGPointMake(w/2 - 30, h/2)];
            [path addLineToPoint:CGPointMake(w/2 + 30, h/2)];
            [path moveToPoint:CGPointMake(w/2, h/2 - 30)];
            [path addLineToPoint:CGPointMake(w/2, h/2 + 30)];

            dispatch_async(dispatch_get_main_queue(), ^{
                self.espLayer.path = path.CGPath;
            });
            
            [NSThread sleepForTimeInterval:0.016];
        }
    }
}
@end
