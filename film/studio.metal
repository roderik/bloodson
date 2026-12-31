// A miniature pressing with a machined centre and eight ceramic plungers.
// World units are relative to the red label radius. Z points at the lens.
#include <metal_stdlib>
using namespace metal;
struct Exposure { uint w,h,frame,shot,taps; };
struct Pose { float time, swivel, lift, phase; int shot; };

float2 turn(float2 p,float a) {
    float c=cos(a), s=sin(a);
    return float2(c*p.x-s*p.y,s*p.x+c*p.y);
}
float slab(float a,float b,float bevel) {
    float2 q=float2(a,b)+bevel;
    return length(max(q,0.f))+min(max(q.x,q.y),0.f)-bevel;
}
float2 nearer(float2 a,float2 b) { return a.x<b.x?a:b; }
float pulse(float t) { return exp(-6.f*fract(max(t,0.f))); }

float2 mapSet(float3 p,Pose k) {
    float r=length(p.xy);
    float2 d=float2(slab(r-2.62f,abs(p.z+.132f)-.132f,.036f),1);
    d=nearer(d,float2(slab(r-2.57f,abs(p.z+.257f)-.047f,.019f),2));
    if(r>1.35f) return float2(min(d.x,r-1.12f),d.y);
    p.xy=turn(p.xy,k.swivel);
    d=nearer(d,float2(slab(r-1.065f,abs(p.z-.022f)-.055f,.017f),2));
    d=nearer(d,float2(slab(r-1.018f,abs(p.z-.074f)-.065f,.033f),3));
    d=nearer(d,float2(slab(r-.966f,abs(p.z-.132f)-.028f,.018f),4));
    if(r>.99f) return float2(min(d.x,r-.84f),d.y);
    for(int i=0;i<5;i++) {
        float t=float(i);
        float a=k.time-.25f*t;
        float travel=k.lift*(.17f+.10f*sin(k.time*3.2f+t*1.73f));
        float z=.254f+travel+.065f*pulse(a*2.f)*smoothstep(0.f,.07f,a);
        if(k.shot==1||k.shot==5||k.shot==7) {
            float u=saturate(a/.36f);
            z+=.75f*pow(1.f-u,2.f)-.036f*sin(6.28f*u);
        }
        float x=p.x-(t-2.f)*.286f;
        float outer=i==4?.47f:(i==3?.60f:.67f);
        float y=max(abs(p.y)-outer+.104f,0.f);
        if(i>1) {
            float gap=i==2?.037f:(i==3?.127f:.196f);
            y=max(y,gap+.104f-abs(p.y));
        }
        float l=length(float2(x,y));
        float slot=slab(l-.126f,abs(p.z-.155f)-.014f,.01f);
        d=nearer(d,float2(slot,5));
        float metal=slab(l-.092f,abs(p.z-(z-.077f))-.059f,.014f);
        d=nearer(d,float2(metal,2));
        d=nearer(d,float2(slab(l-.102f,abs(p.z-z)-.068f,.043f),6.f+t));
    }
    return d;
}

float3 norm(float3 p,Pose k) {
    const float2 e=float2(.0008f,0);
    return normalize(float3(mapSet(p+e.xyy,k).x-mapSet(p-e.xyy,k).x,
                            mapSet(p+e.yxy,k).x-mapSet(p-e.yxy,k).x,
                            mapSet(p+e.yyx,k).x-mapSet(p-e.yyx,k).x));
}
float3 studio(float3 r,float t) {
    float3 a=normalize(float3(-.86,.56,.64));
    float3 b=normalize(float3(.91,-.52,.23));
    float rail=exp(-160.f*pow(abs(dot(r,normalize(float3(.26,1,.31)))),2.f));
    float hot=pow(saturate(dot(r,a)),38.f);
    float fill=pow(saturate(dot(r,b)),21.f);
    return float3(.036,.017,.024)+float3(1,.82,.71)*(hot*4.f+rail*.94f)
        +float3(1,.018,.009)*fill*3.f
        +float3(.90,.92,1)*1.7f*exp(-240.f*pow(abs(r.x+.32f+.21f*sin(t)),2.f))*saturate(r.z)
        +float3(.30,.012,.023)*saturate(-r.y);
}

float3 shade(float3 p,float3 ray,float id,Pose k) {
    float3 n=norm(p,k);
    float r=length(p.xy);
    float3 refl=reflect(ray,n);
    float fres=pow(1.f-saturate(dot(n,-ray)),4.f);
    float3 env=studio(refl,k.time*.63f);
    float3 light=normalize(float3(-.8,.84,.73));
    float diff=.16f+.84f*saturate(dot(light,n));
    float occ=1.f;
    if (r<1.22f) {
        for(int i=1;i<=4;i++) {
            float d=.042f*float(i);
            occ-=saturate(1.f-mapSet(p+n*d,k).x/d)*.18f;
        }
        float shadow=1;
        float h=.008f;
        for(int j=0;j<10&&h<.62f;j++) {
            float stepD=mapSet(p+n*.0025f+light*h,k).x;
            shadow=min(shadow,6.f*stepD/h);
            h+=clamp(stepD,.015f,.10f);
        }
        diff*=.38f+.62f*saturate(shadow);
    }
    float3 col;
    if(id<1.5f) {
        float2 axis=normalize(p.xy);
        float a=atan2(axis.y,axis.x);
        float red=exp(-13.f*pow(abs(sin(a+.17f+.17f*sin(k.time*1.38f))),2.f));
        float pearl=exp(-14.f*pow(abs(sin(a-1.04f+.19f*cos(k.time))),2.f));
        float groove=.78f+.052f*sin(r*425.f+k.phase)+.035f*sin(r*286.f)
                    +.06f*sin(r*78.f+.33f*sin(3.f*a));
        groove*=1.f-.48f*smoothstep(.95f,1.f,cos(r*21.f));
        float track=step(1.14f,r)*step(r,2.54f);
        float3 ink=float3(.009,.008,.015)+float3(.53,.042,.051)*red*.71f
                     +float3(.145,.14,.16)*pearl;
        col=ink*mix(.34f,groove,track)+env*(.023f+.51f*fres);
        col+=float3(.84,.55,.39)*.3f*smoothstep(.992f,.999f,cos(a*126.f+k.phase))*step(2.552f,r);
        col+=float3(.4,.005,.01)*exp(-16.f*abs(r-1.06f));
    } else if(id<2.5f) {
        col=float3(.09,.055,.044)*diff+env*float3(.96,.85,.81);
    } else if(id<4.5f) {
        float3 ruby=float3(.64,.004,.022)*(1.1f+.55f*p.y-.32f*p.x);
        col=ruby*(diff+.24f)+env*(.065f+.71f*fres);
        if(id>3.5f) {
            float ring=(1.f-smoothstep(.0004f,.0025f,abs(r-.91f)));
            col*=1.f-.43f*ring;
            col+=float3(.75,.05,.018)*exp(-25.f*abs(r-.958f));
        }
    } else if(id<5.5f) {
        col=float3(.048,.0008,.003)+env*.03f;
    } else {
        float i=id-6.f;
        float3 milk=mix(float3(1,.90,.76),float3(1,.42,.29),smoothstep(2.f,4.f,i));
        float beam=.5f+.5f*cos(i*1.37f-3.6f*k.time);
        col=milk*(.36f+diff*1.23f+beam*.33f)+env*.25f;
        col=mix(float3(.48,.054,.021)+env*.32f,col,smoothstep(.13f,.8f,n.z));
    }
    return col*clamp(occ,.14f,1.f);
}

float3 trace(float2 uv,Pose k) {
    float t=k.time;
    if(k.shot==9) t*=1.68f;
    float u=smoothstep(.12f,2.55f,t);
    float tilt=mix(1.24f,.36f,u)-.13f*sin(.84f*t);
    float orbit=mix(-.69f,.12f,u)+.09f*t;
    float dist=mix(2.8f,9.35f,u)+.24f*sin(1.45f*t);
    float2 center=float2(0);
    // Cut on the downbeat. Sliding all five bright bars through one spot
    // gives a strobe, so move the camera to the title mark between shots.
    if(k.shot==0||k.shot==9) {
        float cut=k.shot==9?1.68f:2.f;
        if(t>=cut) {
            center.x=1.17f;
            dist=9.32f+.17f*(t-cut);
            tilt=.46f-.15f*sin(.91f*t);
        } else {
            dist=mix(3.8f,7.8f,smoothstep(0.f,cut,t));
            tilt=mix(.99f,.55f,smoothstep(0.f,cut,t));
        }
    }
    if(k.shot==1||k.shot==5||k.shot==7) {
        u=smoothstep(0.f,k.shot==1?3.7f:1.94f,t);
        dist=mix(6.9f,8.7f,u);
        tilt=mix(.66f,.23f,u);
        orbit=.05f-.36f*u;
        center=float2(0,k.shot==1?.17f:0.f);
    }
    if(k.shot==2||k.shot==3||k.shot==6||k.shot==8) {
        u=smoothstep(0.f,1.32f,t);
        center=k.shot==2?float2(0,.61f):float2(1.18f,0);
        dist=mix(k.shot==2?9.7f:7.5f,k.shot==2?15.8f:9.6f,u)+.23f*t;
        tilt=1.f-.58f*u+.09f*cos(t);
        orbit=-.65f+.37f*t;
    }
    if(k.shot==6||k.shot==8) {
        center=float2(-.054f,.44f);
        dist=mix(11.2f,23.2f,u)+.34f*t;
        if(k.shot==8) { tilt=.67f-.43f*u; orbit=-.85f+.5f*t; }
    }
    if(k.shot==7) dist*=1.48f;
    float3 eye=float3(sin(orbit)*sin(tilt),-cos(orbit)*sin(tilt),cos(tilt))*dist;
    float3 fwd=normalize(-eye);
    float3 right=normalize(cross(fwd,float3(0,1,0)));
    float3 up=cross(right,fwd);
    float2 xy=uv-center;
    float3 ray=normalize(fwd*3.75f+xy.x*right+xy.y*up);
    float3 bg=float3(.0038,.004,.008)+float3(.15,.001,.009)*exp(-1.06f*dot(xy,xy));
    float depth=max(.01f,dist-3.35f);
    for(int i=0;i<95;i++) {
        float3 p=eye+ray*depth;
        float2 m=mapSet(p,k);
        if(m.x<.00058f) return shade(p,ray,m.y,k);
        depth+=m.x;
        if(depth>dist+3.35f||p.z<-.32f) break;
    }
    return bg;
}

kernel void expose(device uchar4 *out [[buffer(0)]],constant Exposure &e [[buffer(1)]],
                   uint2 pos [[thread_position_in_grid]]) {
    float3 rgb=0;
    for(uint i=0;i<e.taps;i++) {
        float u=(float(i)+.5f)/float(e.taps);
        float t=max(0.f,(float(e.frame)+.48f*(u-.5f))/60.f);
        float2 jitter=float2(u,fract(.33f+.61803399f*float(i)));
        float2 uv=(2.f*(float2(pos)+jitter)-float2(e.w,e.h))/float(e.h);
        uv.y=-uv.y;
        float swirl=.14f*sin(1.16f*t)-.28f*exp(-t*1.6f);
        if(e.shot==1||e.shot==5||e.shot==7) swirl=.25f*cos(1.1f*t);
        Pose k={t,swirl,.45f+.3f*sin(t*1.75f),t*2.9f,int(e.shot)};
        rgb+=trace(uv,k);
    }
    rgb/=float(e.taps);
    // Soft shoulder keeps specular strips intact in the SDR print.
    rgb=pow(saturate((rgb*(2.1f*rgb+.16f))/(rgb*(2.15f*rgb+.71f)+.19f)),float3(.455f));
    out[pos.y*e.w+pos.x]=uchar4(uchar3(rgb*255.f+.5f),255);
}
