using UnityEngine;
using System;

namespace Plotik
{
    // Original stereo surf and foley. Keep Unity calls and heap allocations off the audio thread.
    [RequireComponent(typeof(AudioSource))]
    public sealed class Ambience : MonoBehaviour
    {
        public volatile bool Walking,Wet,Wood;
        public volatile float Level;
        public volatile int Weather;
        uint seed=4589721;
        double time,step;
        float bass,wind,hiss,filter;
        int rate;
        AudioClip silence;

        void Awake()
        {
            rate=AudioSettings.outputSampleRate;
            if(rate<=0)rate=48000;
            var src=GetComponent<AudioSource>();
            src.loop=true;
            src.playOnAwake=false;
            silence=src.clip=AudioClip.Create("Tides",rate,2,rate,false);
            src.Play();
        }
        float Noise()
        {
            seed=unchecked(seed*1664525u+1013904223u);
            return seed/2147483648f-1;
        }
        void OnAudioFilterRead(float[] data,int channels)
        {
            if(rate<=0)return;
            double dt=1.0/rate;
            float g=Level;
            for(int i=0;i<data.Length;i+=channels)
            {
                time+=dt;
                float n=Noise();
                bass+=(n-bass)*.013f;
                wind+=(n-wind)*.035f;
                hiss+=(n-hiss)*.215f;
                double surge=.52+.26*Math.Sin(time*1.12)+.19*Math.Sin(time*.81);
                float body=bass*.74f+(wind-bass)*(float)surge+(hiss-wind)*.123f*(float)(surge*surge);
                if(Weather==1||Weather==2)body+=n*.047f+wind*(Weather==2?.59f:.24f);
                if(Walking)
                {
                    step=(step+dt)%.43;
                    float impact=(float)Math.Exp(-step*23);
                    body+=impact*(Wood?.14f*(float)Math.Sin(step*821)*impact+wind*.62f:hiss*.32f);
                }
                else step=0;
                filter+=(body-filter)*(Wet?.024f:.82f);
                for(int j=0;j<channels;j++)data[i+j]=g*(filter+Noise()*(Wet?.001f:.005f));
            }
        }
        void OnDestroy(){if(silence)Destroy(silence);}
    }
}
