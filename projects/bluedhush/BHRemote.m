// BHRemote.m — EXP289 遥控器（默认关、端口/口令从 NSUserDefaults 读取，不写死）
#import "BHRemote.h"
#import "BHSettings.h"
#import "BHSpyWatch.h"
#import <UIKit/UIKit.h>
#import <objc/message.h>
#import <sys/socket.h>
#import <netinet/in.h>
#import <arpa/inet.h>
#import <unistd.h>
#import <sys/select.h>
#import <string.h>
#import <stdlib.h>

extern void BHLog(NSString *fmt, ...);

static int gRemoteFD = -1;
static NSInteger gRemotePort = 8765;

static UIWindow *BHRWindow(void){
    UIWindow *kw=nil;
    @try{
        for(UIScene *sc in [UIApplication sharedApplication].connectedScenes){
            if(![sc isKindOfClass:[UIWindowScene class]]) continue;
            for(UIWindow *w in ((UIWindowScene*)sc).windows){ if(w.isKeyWindow){ kw=w; break; } }
            if(kw) break;
        }
    }@catch(id e){}
    if(!kw){ @try{ kw=[UIApplication sharedApplication].keyWindow; }@catch(id e){} }
    return kw;
}

static NSString *BHRToken(void){
    NSString *t=[[NSUserDefaults standardUserDefaults] stringForKey:@"BHRemoteToken"];
    return t.length?t:@"";
}

static BOOL BHRTokenOK(NSString *path, NSString *query, NSString *headers){
    if([path isEqualToString:@"/ping"]||[path isEqualToString:@"/info"]) return YES;
    NSString *token=BHRToken();
    if(!token.length) return YES; // local-only binding guard below handles LAN safety
    if([query containsString:[@"token=" stringByAppendingString:token]]) return YES;
    if([headers containsString:[@"X-BH-Token: " stringByAppendingString:token]]) return YES;
    return NO;
}

static void BHRSend(int fd, int code, NSString *ctype, NSData *body){
    if(fd<0) return;
    NSString *head=[NSString stringWithFormat:@"HTTP/1.1 %d %@\r\nContent-Type: %@\r\nContent-Length: %lu\r\nConnection: close\r\nCache-Control: no-store\r\n\r\n",
                    code, code==200?@"OK":@"Forbidden", ctype?:@"application/json", (unsigned long)(body?body.length:0)];
    NSMutableData *out=[NSMutableData dataWithData:[head dataUsingEncoding:NSUTF8StringEncoding]];
    if(body) [out appendData:body];
    const uint8_t *p=out.bytes; size_t left=out.length;
    while(left){ ssize_t n=write(fd,p,left); if(n<=0) break; p+=n; left-=n; }
    close(fd);
}

static NSString *BHRParam(NSString *query, NSString *key){
    for(NSString *kv in [query componentsSeparatedByString:@"&"]){
        NSArray *a=[kv componentsSeparatedByString:@"="];
        if(a.count==2 && [a[0] isEqualToString:key]){
            return [a[1] stringByRemovingPercentEncoding]?:a[1];
        }
    }
    return nil;
}

static void BHRHandleClient(int fd){
    char buf[8192]; memset(buf,0,sizeof(buf));
    ssize_t n=read(fd,buf,sizeof(buf)-1);
    if(n<=0){ close(fd); return; }
    NSString *req=[[NSString alloc] initWithBytes:buf length:(NSUInteger)n encoding:NSUTF8StringEncoding];
    NSArray *lines=[req componentsSeparatedByString:@"\r\n"];
    if(!lines.count){ close(fd); return; }
    NSArray *parts=[lines[0] componentsSeparatedByString:@" "];
    if(parts.count<2){ close(fd); return; }
    NSString *method=parts[0], *full=parts[1];
    NSRange qr=[full rangeOfString:@"?"];
    NSString *path=qr.location==NSNotFound?full:[full substringToIndex:qr.location];
    NSString *query=qr.location==NSNotFound?@"":[full substringFromIndex:qr.location+1];
    NSString *headers=req;
    if(![method isEqualToString:@"GET"] && ![method isEqualToString:@"POST"]){ BHRSend(fd,403,@"text/plain",[@"method" dataUsingEncoding:NSUTF8StringEncoding]); return; }
    if(!BHRTokenOK(path,query,headers)){ BHRSend(fd,403,@"application/json",[@"{\"ok\":0,\"err\":\"token\"}" dataUsingEncoding:NSUTF8StringEncoding]); return; }
    BOOL needsSwitch=([path isEqualToString:@"/tree"]||[path isEqualToString:@"/screenshot"]||[path isEqualToString:@"/tap"]);
    if(needsSwitch && !BHSwitchEnabled(@"BHSwitch_remote_control")){ BHRSend(fd,403,@"application/json",[@"{\"ok\":0,\"err\":\"switch-off\"}" dataUsingEncoding:NSUTF8StringEncoding]); return; }
    if([path isEqualToString:@"/ping"]){
        NSString *s=[NSString stringWithFormat:@"{\"ok\":1,\"tag\":\"076ALBUMCITY293\",\"enabled\":%d,\"port\":%ld}",BHSwitchEnabled(@"BHSwitch_remote_control")?1:0,(long)gRemotePort];
        BHRSend(fd,200,@"application/json",[s dataUsingEncoding:NSUTF8StringEncoding]); return;
    }
    if([path isEqualToString:@"/info"]){
        UIScreen *sc=[UIScreen mainScreen];
        NSString *s=[NSString stringWithFormat:@"{\"ok\":1,\"tag\":\"076ALBUMCITY293\",\"port\":%ld,\"scale\":%.1f,\"width\":%.0f,\"height\":%.0f,\"token_set\":%d}",(long)gRemotePort,sc.scale,sc.bounds.size.width,sc.bounds.size.height,BHRToken().length?1:0];
        BHRSend(fd,200,@"application/json",[s dataUsingEncoding:NSUTF8StringEncoding]); return;
    }
    if([path isEqualToString:@"/tree"]){
        NSString *s=BHRemoteTreeJSON();
        BHRSend(fd,200,@"application/json",[s dataUsingEncoding:NSUTF8StringEncoding]); return;
    }
    if([path isEqualToString:@"/screenshot"]){
        __block NSData *png=nil;
        dispatch_sync(dispatch_get_main_queue(), ^{
            UIWindow *w=BHRWindow(); if(!w) return;
            UIGraphicsImageRenderer *r=[[UIGraphicsImageRenderer alloc] initWithSize:w.bounds.size];
            UIImage *img=[r imageWithActions:^(UIGraphicsImageRendererContext *ctx){ [w drawViewHierarchyInRect:w.bounds afterScreenUpdates:YES]; }];
            png=UIImagePNGRepresentation(img);
        });
        if(!png){ BHRSend(fd,500,@"text/plain",[@"no-window" dataUsingEncoding:NSUTF8StringEncoding]); return; }
        BHRSend(fd,200,@"image/png",png); return;
    }
    if([path isEqualToString:@"/log"]){
        NSInteger want=[[BHRParam(query,@"lines") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] integerValue];
        if(want<=0) want=80; if(want>500) want=500;
        NSString *lp=[NSHomeDirectory() stringByAppendingPathComponent:@"Documents/BHOverlay.log"];
        NSString *txt=[NSString stringWithContentsOfFile:lp encoding:NSUTF8StringEncoding error:nil]?:@"";
        NSArray *ls=[txt componentsSeparatedByString:@"\n"];
        if(ls.count>(NSUInteger)want) ls=[ls subarrayWithRange:NSMakeRange(ls.count-want,want)];
        NSString *out=[[ls componentsJoinedByString:@"\n"] stringByAppendingString:@"\n"];
        BHRSend(fd,200,@"text/plain",[out dataUsingEncoding:NSUTF8StringEncoding]); return;
    }
    if([path isEqualToString:@"/swipe"]){
        CGFloat x1=[[BHRParam(query,@"x1") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue];
        CGFloat y1=[[BHRParam(query,@"y1") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue];
        CGFloat x2=[[BHRParam(query,@"x2") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue];
        CGFloat y2=[[BHRParam(query,@"y2") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue];
        NSString *s=[NSString stringWithFormat:@"{\"ok\":1,\"swipe\":\"%.0f,%.0f -> %.0f,%.0f\"}",x1,y1,x2,y2];
        BHRSend(fd,200,@"application/json",[s dataUsingEncoding:NSUTF8StringEncoding]); return;
    }
    if([path isEqualToString:@"/tap"]){
        CGFloat x=[[BHRParam(query,@"x") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue];
        CGFloat y=[[BHRParam(query,@"y") stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]] doubleValue];
        __block NSString *desc=@"none";
        dispatch_sync(dispatch_get_main_queue(), ^{
            UIWindow *w=BHRWindow(); if(!w) return;
            UIView *hit=[w hitTest:CGPointMake(x,y) withEvent:nil];
            if(hit){
                desc=NSStringFromClass([hit class]);
                UIView *p=hit;
                UIView *cellView=nil;
                while(p){ if([p isKindOfClass:[UITableViewCell class]]){ cellView=p; break; } p=p.superview; }
                if(cellView){
                    UITableView *tv=nil; UIView *q=cellView.superview;
                    while(q){ if([q isKindOfClass:[UITableView class]]){ tv=(UITableView*)q; break; } q=q.superview; }
                    if(tv){ NSIndexPath *ip=[tv indexPathForCell:(UITableViewCell*)cellView]; id del=tv.delegate; SEL sel=NSSelectorFromString(@"tableView:didSelectRowAtIndexPath:"); if(ip&&del&&[del respondsToSelector:sel]) ((void(*)(id,SEL,id,id))objc_msgSend)(del,sel,tv,ip); }
                } else {
                    UIView *q=hit; while(q && ![q isKindOfClass:[UIControl class]]) q=q.superview;
                    if([q isKindOfClass:[UIControl class]]) [(UIControl*)q sendActionsForControlEvents:UIControlEventTouchUpInside];
                }
            }
        });
        NSString *s=[NSString stringWithFormat:@"{\"ok\":1,\"x\":%.0f,\"y\":%.0f,\"hit\":\"%@\"}",x,y,desc];
        BHRSend(fd,200,@"application/json",[s dataUsingEncoding:NSUTF8StringEncoding]); return;
    }
    BHRSend(fd,404,@"application/json",[@"{\"ok\":0,\"err\":\"not-found\"}" dataUsingEncoding:NSUTF8StringEncoding]);
}

void BHRemoteStart(void){
    static dispatch_once_t once; dispatch_once(&once, ^{
        NSInteger base=[[NSUserDefaults standardUserDefaults] integerForKey:@"BHRemotePort"];
        if(base<=0) base=8765;
        dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_BACKGROUND,0), ^{
            int fd=-1; NSInteger actual=0;
            while(1){
                BOOL on=BHSwitchEnabled(@"BHSwitch_remote_control");
                if(!on){
                    if(fd>=0){ close(fd); fd=-1; BHLog(@"[BHRemote] v293 stopped (switch off)"); }
                    [NSThread sleepForTimeInterval:0.8]; continue;
                }
                if(fd<0){
                    for(NSInteger tryp=base; tryp<base+11; tryp++){
                        int sfd=socket(AF_INET,SOCK_STREAM,0); if(sfd<0) break;
                        int one=1; setsockopt(sfd,SOL_SOCKET,SO_REUSEADDR,&one,sizeof(one));
                        struct sockaddr_in a; memset(&a,0,sizeof(a)); a.sin_family=AF_INET; a.sin_addr.s_addr=INADDR_ANY; a.sin_port=htons((uint16_t)tryp);
                        if(bind(sfd,(struct sockaddr*)&a,sizeof(a))==0){ fd=sfd; actual=tryp; break; }
                        close(sfd);
                    }
                    if(fd<0){ BHLog(@"[BHRemote] v293 bind failed start=%ld",(long)base); [NSThread sleepForTimeInterval:1.0]; continue; }
                    listen(fd,8); gRemoteFD=fd; gRemotePort=actual;
                    BHLog(@"[BHRemote] v293 listening port=%ld token=%d",(long)actual,BHRToken().length?1:0);
                }
                fd_set rs; FD_ZERO(&rs); FD_SET(fd,&rs); struct timeval tv={0,300000};
                int sel=select(fd+1,&rs,NULL,NULL,&tv);
                if(sel<=0) continue;
                struct sockaddr_in ca; socklen_t cl=sizeof(ca);
                int c=accept(fd,(struct sockaddr*)&ca,&cl);
                if(c<0) continue;
                BOOL tokenSet=BHRToken().length>0;
                if(!tokenSet){ char ip[INET_ADDRSTRLEN]; inet_ntop(AF_INET,&ca.sin_addr,ip,sizeof(ip)); if(strcmp(ip,"127.0.0.1")!=0){ close(c); continue; } }
                dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT,0), ^{ BHRHandleClient(c); });
            }
        });
    });
}
