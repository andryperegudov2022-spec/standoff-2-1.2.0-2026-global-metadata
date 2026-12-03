#import "ViewController.h"
#import <QuartzCore/QuartzCore.h>
#import <mach/mach.h>

typedef struct { float x, y, z; } Vector3;
typedef struct { float m[4][4]; } Matrix4x4;

// ТЕСТОВЫЕ ОФФСЕТЫ (заменим, когда найдем точные)
#define OFFSET_CAMERA_MAIN 0x0000000 
#define OFFSET_CAMERA_VIEW 0x120
#define OFFSET_TRANSFORM_POS 0x38

@interface ViewController ()
@property (nonatomic, strong) CAShapeLayer *espLayer;
@property (nonatomic, assign) BOOL isRunning;
@property (nonatomic, assign) uintptr_t unityBase;
@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    
    self.espLayer = [CAShapeLayer layer];
    self.espLayer.frame = self.view.bounds;
    self.espLayer.strokeColor = [UIColor greenColor].CGColor; // Зеленый для теста
    self.espLayer.fillColor = [UIColor clearColor].CGColor;
    self.espLayer.lineWidth = 2.0;
    [self.view.layer addSublayer:self.espLayer];
    
    // В реальности нужно найти PID Standoff 2 через sysctl
    // _gameTask = ...;
    
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        self.isRunning = YES;
        [self runESPLoop];
    });
}

- (uintptr_t)readPtr:(uintptr_t)addr {
    uintptr_t val = 0; 
    vm_size_t size = sizeof(val);
    if (_gameTask != 0) {
        vm_read_overwrite(_gameTask, (vm_address_t)addr, size, (vm_address_t)&val, &size);
    }
    return val;
}

- (Matrix4x4)readMatrix:(uintptr_t)addr {
    Matrix4x4 mat = {0};
    vm_size_t size = sizeof(mat);
    if (_gameTask != 0) {
        vm_read_overwrite(_gameTask, (vm_address_t)addr, size, (vm_address_t)&mat, &size);
    }
    return mat;
}

- (Vector3)readVector3:(uintptr_t)addr {
    Vector3 vec = {0,0,0};
    vm_size_t size = sizeof(vec);
    if (_gameTask != 0) {
        vm_read_overwrite(_gameTask, (vm_address_t)addr, size, (vm_address_t)&vec, &size);
    }
    return vec;
}

// Математика перевода 3D в 2D
- (BOOL)worldToScreen:(Vector3)worldPos matrix:(Matrix4x4)viewMatrix screen:(Vector2 *)screenPos {
    float w = viewMatrix.m[3][0] * worldPos.x + viewMatrix.m[3][1] * worldPos.y + viewMatrix.m[3][2] * worldPos.z + viewMatrix.m[3][3];
    if (w < 0.01f) return NO;

    float x = viewMatrix.m[0][0] * worldPos.x + viewMatrix.m[0][1] * worldPos.y + viewMatrix.m[0][2] * worldPos.z + viewMatrix.m[0][3];
    float y = viewMatrix.m[1][0] * worldPos.x + viewMatrix.m[1][1] * worldPos.y + viewMatrix.m[1][2] * worldPos.z + viewMatrix.m[1][3];

    CGFloat screenWidth = self.view.bounds.size.width;
    CGFloat screenHeight = self.view.bounds.size.height;

    screenPos->x = (screenWidth / 2.0f) + (screenWidth / 2.0f) * (x / w);
    screenPos->y = (screenHeight / 2.0f) - (screenHeight / 2.0f) * (y / w);
    return YES;
}

- (void)runESPLoop {
    while (_isRunning) {
        @autoreleasepool {
            UIBezierPath *path = [UIBezierPath bezierPath];
            
            // 1. Читаем камеру (пока с тестовым оффсетом)
            uintptr_t cameraPtr = [self readPtr:_unityBase + OFFSET_CAMERA_MAIN];
            if (cameraPtr != 0) {
                Matrix4x4 viewMatrix = [self readMatrix:cameraPtr + OFFSET_CAMERA_VIEW];
                
                // 2. Тестовая позиция (центр карты)
                Vector3 testPos = {0, 0, 0}; 
                Vector2 screenPos = {0, 0};
                
                // 3. Пробуем перевести в 2D
                if ([self worldToScreen:testPos matrix:viewMatrix screen:&screenPos]) {
                    // Если матрица правильная, мы увидим квадрат в точке 0,0
                    [path moveToPoint:CGPointMake(screenPos.x - 20, screenPos.y - 20)];
                    [path addLineToPoint:CGPointMake(screenPos.x + 20, screenPos.y - 20)];
                    [path addLineToPoint:CGPointMake(screenPos.x + 20, screenPos.y + 20)];
                    [path addLineToPoint:CGPointMake(screenPos.x - 20, screenPos.y + 20)];
                    [path closePath];
                }
            }
            
            dispatch_async(dispatch_get_main_queue(), ^{
                self.espLayer.path = path.CGPath;
            });
            
            [NSThread sleepForTimeInterval:0.016];
        }
    }
}
@end
