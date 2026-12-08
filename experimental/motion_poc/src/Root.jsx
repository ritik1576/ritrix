import React from 'react';
import { Composition } from 'remotion';
import { Episode04PoC } from './Episode04PoC';
import { Episode04Production } from './Episode04Production';

export function RemotionRoot() {
  return (
    <>
      <Composition
        id="Episode04PoC"
        component={Episode04PoC}
        durationInFrames={420}
        fps={30}
        width={1080}
        height={1920}
      />
      <Composition
        id="Episode04Production"
        component={Episode04Production}
        durationInFrames={1562}
        fps={30}
        width={1080}
        height={1920}
      />
    </>
  );
}
