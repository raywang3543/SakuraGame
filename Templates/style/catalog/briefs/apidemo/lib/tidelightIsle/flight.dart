import 'dart:math';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Quaternion, Vector3;

import 'island.dart';
import 'effects.dart';

Quaternion rotX(double a)=>Quaternion.axisAngle(Vector3(1,0,0),a);
Quaternion rotY(double a)=>Quaternion.axisAngle(Vector3(0,1,0),a);
Quaternion rotZ(double a)=>Quaternion.axisAngle(Vector3(0,0,1),a);

// Pose and tangent come from the same orbit, including the slow change
// in its radius. Trail samples use this function at earlier times.
(Vector3,Quaternion) whalePose(double t) {
  final phase=t*.135+.03, wave=sin(phase), crest=cos(phase);
  final a=t*.047+2.85-.275*wave, r=1+.17*wave;
  final dr=.17*.135*crest, da=.047-.275*.135*crest;
  final vx=17.7*(dr*cos(a)-r*sin(a)*da);
  final vz=14.1*(dr*sin(a)+r*cos(a)*da);
  final vy=.8775*cos(phase+.84);
  final pos=Vector3(17.7*r*cos(a),-2.1+6.5*sin(phase+.84),14.1*r*sin(a)-1.87);
  return (pos, rotY(atan2(-vz,vx))*rotZ(.73*atan2(vy,sqrt(vx*vx+vz*vz)))*rotX(.43+.16*sin(t*.12)));
}

class Flight {
  final scene=Scene();
  final camera=PerspectiveCamera(fovNear:.12,fovFar:240)..target=Vector3(-2.86,3.29,0);
  late final Island island;
  late final Effects effects;
  double _t=0;
  bool paused=false,locked=false,dragging=false;
  bool _returning=false;
  double _az=.32,_el=.3,_radius=42;
  double _goalAz=.32,_goalEl=.3,_goalRadius=42,_idle=0;

  static Future<Flight> load(double aspect) async {
    await Scene.initializeStaticResources();
    final f=Flight();
    try{
      f.scene
        ..skybox=Skybox(await loadFmatSky('$directory/sunset.fmat'))
        ..toneMapping=ToneMappingMode.linear
        ..antiAliasingMode=AntiAliasingMode.fxaa
        ..directionalLight=DirectionalLight(
          direction:Vector3(15,-27,-18).normalized(),
          intensity:2.27,castsShadow:true,shadowCascadeCount:1,shadowMaxDistance:91,
          shadowMapResolution:4096, shadowDepthBias:.011, shadowNormalBias:.027,
          shadowFilter:DirectionalShadowFilter.fixedPcf,shadowCasterFaces:ShadowCasterFaces.back);
      final solid=await loadFmatMaterial('$directory/voxel.fmat');
      f.island=await Island.build(f.scene,solid);
      f.effects=Effects(f.scene,f.island,solid,await loadFmatMaterial('$directory/glow.fmat'));
      f.resize(aspect);
      f.tick(Duration.zero,0);
      await f.scene.warmUp([RenderView(camera:f.camera)]);
      return f;
    }catch(_){
      f.scene.dispose();
      rethrow;
    }
  }

  void resize(double aspect){
    camera.fovRadiansY=2*atan(tan(35*pi/360)*max(1.0,1.56/aspect));
  }

  void reset(){
    _goalAz=.32+((_az-.32)/(2*pi)).round()*2*pi;
    _goalEl=.3;
    _goalRadius=42;
    _idle=6.5;
    _returning=true;
  }

  void toggleLock(){
    locked=!locked;
    _goalAz=_az;
    _idle=0;
  }

  void drag(double dx,double dy){
    _goalAz-=dx*.0042;
    _goalEl=(_goalEl+dy*.0031).clamp(-.06,1.12);
    _idle=8.5;
    _returning=false;
  }

  void zoom(double factor){
    _goalRadius=(_goalRadius*factor).clamp(17,65);
    _idle=8.5;
    _returning=false;
  }

  void tick(Duration elapsed,double dt){
    _idle-=dt;
    if(!paused){
      _t+=dt;
      if(!dragging&&!locked&&_idle<=0) _goalAz+=dt*.016;
      _move(_t);
      effects.animate(_t);
    }
    final k=1-exp(-dt*(_returning?5.2:12));
    _az+=(_goalAz-_az)*k;
    _el+=(_goalEl-_el)*k;
    _radius+=(_goalRadius-_radius)*k;
    camera.position=camera.target+Vector3(sin(_az)*cos(_el),sin(_el),cos(_az)*cos(_el))*_radius;
    effects.faceCamera(camera);
  }

  void _move(double t){
    final beat=t*.89;
    island['isle']
      ..position=Vector3(0,.19*sin(beat+.15)+.075*sin(t*.39),0)
      ..rotation=rotX(.015*sin(t*.51))*rotZ(.016*sin(beat-.4));
    island['neck'].rotation=rotY(-.095)*rotZ(.033*sin(t*.64+.5));
    island['boat'].rotation=rotX(.023*sin(t*.84))*rotY(-.48)*rotZ(.026*sin(t*1.13));
    for(final side in [-1,1]){
      island['front$side'].rotation=rotX(side*(.13+.27*sin(beat+.64)))*rotY(side*.075*cos(beat))*rotZ(.03*cos(beat));
      island['rear$side'].rotation=rotX(side*(-.07+.17*sin(beat+2)))*rotY(side*.09*cos(beat))*rotZ(.03*cos(beat));
      island['fluke$side'].rotation=rotX(side*(.17+.22*sin(t*.72+side*.4)))*rotY(side*.08*sin(t*.53));
    }
    final (pos,rotation)=whalePose(t);
    island['whale']..position=pos..rotation=rotation;
    island['tail'].rotation=rotX(.66+.28*cos(t*.58))*rotZ(.28*sin(t*1.02-.9));
    for(int i=0;i<7;i++){
      final a=i*2.399+t*(.18+i*.005),r=2.83+(i%3)*1.08;
      island['gull$i']
        ..position=Vector3(-1.48+cos(a)*r,10.18+i*.24+.48*sin(a*1.5+.3*i),-1.65+sin(a)*r*.89)
        ..rotation=rotY(-a-pi*.5)*rotX(.16*sin(a))*rotZ(.075*sin(2*a));
      final flap=.21+.37*sin(t*(2.9+i*.14)+i*1.6);
      island['left$i'].rotation=rotX(flap);
      island['right$i'].rotation=rotX(-flap);
    }
    island['clouds'].position=Vector3(2.8*sin(t*.019),.12*sin(t*.13),1.6*sin(t*.012));
  }
}
