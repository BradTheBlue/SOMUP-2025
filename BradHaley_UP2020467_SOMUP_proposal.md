### ***Sound and Music Programming Proposal Form***

### ***Name: Brad Haley***



### ***Artefact Title: Doom Fuzz Emulation***



### ***Planned AI Collaboration Tools: ChatGPT (parameter safety validation with DSP sanity checks)***



##### **Initial Proposal**

During my initial idea development, I decided to explore the replication of an iconic guitar pedal, the Hizumitas Fuzz, commonly used in doom and sludge metal. My goal was to design a doom-style fuzz pedal that emulates the Hizumitas using SuperCollider, replicating both the behaviour of the physical pedal and its characteristic guitar tones.



The interface will include a power toggle, a volume control knob, effect controls for sustain and fuzz levels, and a tone control. Creating a dense, compressed distortion with long sustain is the most important characteristic of the pedal. However, I aim to keep the interface simple and intuitive, as it is intended for new users. I will achieve the analogue pedal behaviours using SuperCollider’s synthesis and filtering capabilities.



##### **Theme**

The objective of this project is to recreate the sonic behaviour of the pedal by focusing on heavy saturation, long sustain, and tonal shaping functions. The pedal will produce dense, compressed distortion capable of sustaining notes indefinitely, aligning with the doom metal aesthetic.



To recreate analogue behaviour, I will need to emulate signal instability, harmonic richness, and the specific characteristics of distortion typically found in analogue circuits.



##### **Project Research and AI Collaboration Strategy**

My research into pedal design and digital sound processing shows that doom and sludge metal heavily rely on drive pedals—primarily fuzz—due to their ability to exaggerate saturation and compression. This distorted sound is achieved by pushing physical circuits beyond their normal operating ranges. Based on this, the key areas I will explore include:



1. Non-linear distortion
2. Filtering techniques for tone control
3. Gain staging and its relationship to saturation
4. Signal sustain and compression



###### **Proposed Sources**

SuperCollider Documentation. (n.d.). https://doc.sccode.org



EarthQuaker Devices. (n.d.). Hizumitas Fuzz Pedal User Manual.

https://www.zikinf.com/manuels/earthquaker-devices-hizumitas-manuel-utilisateur-en-es-fr-de-it-80005.pdf



Puckette, M. (2007). The Theory and Technique of Electronic Music. World Scientific.





Edit – 18/12/2025

I have shifted the focus of my project from a traditional fuzz pedal emulation to a drone engine designed to emulate doom-style signals. To make the system more beginner-friendly, it will no longer require MIDI input. Instead, it will use SuperCollider’s internal noise functions as its primary sound generation source, alongside parameters that control multiple aspects of the sound.



I intend to treat this system as an amplifier-style interface, with an emphasis on analogue-inspired behaviour. The project will continue to focus on heavy distortion, long sustain, filtering, and tonal shaping.



##### **Project Development Plan**

During development, I refined the project’s scope toward creating a drone-based sound engine rather than a traditional fuzz pedal emulation. This system focuses on the sonic characteristics of doom guitar signals. Rather than relying on MIDI or live instrument input, the artefact is a self-contained system that uses SuperCollider’s internal sound generation as its primary signal source.



This change allows for greater exploration of texture and makes the artefact accessible to users who do not have MIDI equipment.



Despite this shift, the core ideas from my initial proposal remain central to the project:



1. Heavy distortion and saturation
2. Long sustain
3. Tone shaping through filtering
4. Emulation of analogue behaviour



##### **What Should Users Hear?**

Users should hear slow-moving, heavily saturated, and textured drones that emulate those found in doom metal music. These drones should exhibit:



1. Harmonically dense yet rich distortion
2. Long sustain and bloom effects
3. Pitch instability and slow movement
4. Adjustable brightness and darkness through filtering



##### **How Will Users Interact With the Software?**

Users will interact with the artefact through the SuperCollider GUI. Controls are deliberately limited and macro-driven to ensure accessibility for new users while avoiding overly aggressive parameter behaviour.



The interface includes several knobs that provide immediate audible feedback, alongside a waveform scope that displays the real-time effects of parameter changes on the signal.



##### **What Unique Features Does the Software Offer?**

This artefact exists as a hybrid between an instrument, an effect, and a sound generator. While it originated as a fuzz pedal emulation, it has evolved into a system capable of generating its own sound sources. This approach enables extensive macro control across multiple processing stages, allowing for extreme sustain and tonal shaping without requiring an external audio input.



##### **AI Collaboration Strategy**

AI tools will be used to validate safe parameter ranges for macro controls and to assist in researching and implementing analogue-inspired behaviour within a digital environment.



##### **Technical Specifications**

###### **Input Sources**

SuperCollider internal sound sources (noise-based and oscillator-driven synthesis)

This replaces the original MIDI audio input concept.



###### **Output Sources**

Real-time audio output via monitor speakers or connected headphones



###### **Control Method**

SuperCollider GUI



###### **Assessment Preparation**

The AI collaboration document will clearly identify which sections of code were assisted by AI and explain the reasoning behind its use. A viva voce assessment will be used to demonstrate the drone engine, outlining the signal flow and structure while presenting the current state of the artefact.



In terms of conceptual reflection, a predicted challenge is creating modulation and instability without the result sounding random or uncoordinated. Another concern is managing the number of parameters to avoid creating an unstable system that lacks internal control. Additionally, the use of macro controls to manipulate multiple parameters simultaneously is a new approach for me and presents both technical and creative challenges.

