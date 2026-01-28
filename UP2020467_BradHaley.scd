(
s.waitForBoot({

/*

    SynthDef(\noiseGen, {
        arg out=0, amp=0.5, freq=200, chaos=0.3;

        var sig;
        sig = WhiteNoise.ar(amp) * SinOsc.ar(freq, 0, chaos);
        Out.ar(out, sig!2);
    }).add;

    s.sync;

    x = Synth(\noiseGen);


    w = Window("Noise Generator Control", Rect(100, 100, 400, 300)).front;

    // ControlSpecs for mapping
    aSpec = ControlSpec(0, 1, \lin, 0, 0.5);
    fSpec = ControlSpec(50, 5000, \exp, 0, 200);
    cSpec = ControlSpec(0, 1, \lin, 0, 0.3);

    // Amp slider
    EZSlider(w, Rect(20, 20, 360, 30), "Amp", aSpec, {|sl|
        x.set(\amp, sl.value);
    }, initVal: 0.5);

    // Freq slider
    EZSlider(w, Rect(20, 70, 360, 30), "Frequency", fSpec, {|sl|
        x.set(\freq, sl.value);
    }, initVal: 200);

    // Chaos slider
    EZSlider(w, Rect(20, 120, 360, 30), "Chaos", cSpec, {|sl|
        x.set(\chaos, sl.value);
    }, initVal: 0.3);

    // Free synth when window closes
    w.onClose_({
        x.free;
    });

});
) */

    SynthDef(\droneEngine, {
        |out=0, amp=0.15, root=55, detune=0.15,
         cutoff=1200, rq=0.25,
         lfoRate=0.08, lfoDepth=0.5,
         drift=0.015, motion=0.3,
         noiseAmt=0.03, drive=0.8,
         revMix=0.18, revRoom=0.7, revDamp=0.5,
         texture=0.0, move=0.0|

        var outSig, freqs, oscStack, lfo, filtered, saturated, cabVoice, bloom, smearDelay, panSig, reverbed;
        var textureMacro, moveMacro;  // macro controls
        var textureNoiseAmt, textureDriveAmt, textureRevMix, textureCutoffMul;
        var moveLFORate, moveLFODepth, movePanDepth, movePitchDrift;

        // Macro parameter mapping
        textureMacro = texture.clip(0, 1);
        moveMacro    = move.clip(0, 1);

        // [AI Assisted Values] macros and the safety ranges
        // I used AI assistance to help fill in the safety ranges
		// to ensure that there isn't any excess gain, instability and unusable extremes.
        textureNoiseAmt   = (noiseAmt + (textureMacro * 0.15)).clip(0, 0.25); // Texture Ranges between 0 to 0.25. Stops overwhelming pitch happening

        textureDriveAmt   = (drive + (textureMacro * 1.2)).clip(0.1, 6); // Drive Amount range 0.1 to 6. anything over 6 causes flattening even when using tanh function

        textureRevMix     = (revMix + (textureMacro * 0.35)).clip(0, 1); // Texture Reverb Mix Ranges 0 to 1.

        textureCutoffMul  = (1 - (textureMacro * 0.45)).clip(0.4, 1);   // Cutoff multipler ranges 0.4 to 1. Keeps low signals present during drones

        // Move adds instability, bloom, motion, deeper modulation with the effects
        moveLFORate    = (lfoRate + (moveMacro * 0.15)).clip(0.001, 2); //LFO ranges is 0.001 to 2 Hz. below 0.001 become static sound while above 2hz changes from the slow breathing requirement

        moveLFODepth   = (lfoDepth + (moveMacro * 0.7)).clip(0, 3); //LFO Depth ranges are 0 to 3. keeps modulation in that musical state rather than a chaotic mess

        movePanDepth   = (motion + (moveMacro * 0.5)).clip(0, 1); //Pitch depthges are 0 to 1. Prevents big jumps from Left to Right.
        movePitchDrift = (drift + (moveMacro * 0.03)).clip(0, 0.2);  //Pitch drift ranges are 0 to 0.2. Keeps that analog style of drifting

        // [AI Assisted] Gentle smoothing on critical controls so nothing jumps while active
        amp    = Lag.kr(amp, 0.15);
		// Amplitude Ranges between 0.01 to 0.6 (GUI). Final output is protected by amp.clip + Limiter

        cutoff = Lag.kr(cutoff, 0.20);
        rq     = Lag.kr(rq, 0.20);
        detune = Lag.kr(detune, 0.30);
		// Detune Ranges between 0 to 0.3. Anything above 0.3 becomes unstable, lag allows it to be slow and drone-like

		root    = Lag.kr(root, 0.25);
		drive   = Lag.kr(drive, 0.20);
		revMix  = Lag.kr(revMix, 0.25);
		texture = Lag.kr(texture, 0.25);
		move    = Lag.kr(move, 0.25);

        //help preventing load volme since I increased the volume
        amp = amp.clip(0.0, 0.6);


        // [AI Assisted] Pitch cluster.
		// root (pitch) + slightly detuned unison + sub octave. Intended to replicate the feeling of an instrument. Suboctave adds depth by doubling the wavelength. The detuned unison adds the slow beating movement
        freqs = [
            root.max(10),
            (root * (1 + detune)).max(10),
            (root * 0.5).max(10)
        ];

        // [AI Assisted] Slow breathing LFO (gets deeper with Move knob)
        // It has been intentionally limited to preserve pitch stability while sustained drones occur
        lfo = SinOsc.kr(moveLFORate).range(1 - (moveLFODepth * 0.2), 1 + (moveLFODepth * 0.2));

        // Oscillator mix/stack
        oscStack =
            (Saw.ar(freqs[0] * (1 + LFNoise1.kr(0.12).range(movePitchDrift.neg, movePitchDrift))) * 0.35)
          + (Pulse.ar(freqs[1] * (1 + LFNoise1.kr(0.09).range(movePitchDrift.neg, movePitchDrift)), 0.5) * 0.20)
          + (SinOsc.ar(freqs[2]) * 0.25);

        // Classic amp hiss sound that grows with Texture knob
        oscStack = oscStack + PinkNoise.ar(textureNoiseAmt);

        // Main filter darkens dramatically when Texture increases
        filtered = RLPF.ar(
            oscStack,
            ((cutoff * textureCutoffMul) * lfo).clip(60, 6000),
            rq.clip(0.1, 0.9)
        );
		//Filter safety ranges are 60 to 6k Hz while rq is 0.1 to 0.9 which prevents extreme self oscillation and keeps the resonance controlled

        // Saturation stage gets grittier with texture
        saturated = tanh(filtered * textureDriveAmt);

        // [AI Assisted Values] Rough cabinet EQ with my attempt to mimic a big stack without killing high frequencies
        cabVoice = saturated;

        cabVoice = BLowShelf.ar(cabVoice, 120, 1.0, 3); //Boost low signals without making it muddy

        cabVoice = BPeakEQ.ar(cabVoice, 650, 0.7, 2); //boost low and mids like many cabinet models

        cabVoice = BHiShelf.ar(cabVoice, 3500, 1.0, -6); //reduces the fizziness from the saturation/drive and pulse signal

        cabVoice = LPF.ar(cabVoice, 6000); // removes digital hardness

        // Bloom feedback which Move brings this in for long sustain feel
        bloom = CombC.ar(
            cabVoice,
            0.25,
            (0.03 + (moveMacro * 0.08)).clip(0.02, 0.12),
			//delay time range is 0.02 to 0.12 as seen

            (0.5 + (textureMacro * 2)).clip(0.3, 3)
			//while the decay time for the signal is 0.3 to 3 seconds. These two stop feedback issue and ensure the bloom effect is slow and controllable
        );

        cabVoice = XFade2.ar(cabVoice, bloom, (moveMacro * 0.6 - 0.3).clip(-0.3, 0.3));

        // [AI Assisted] Subtle chorus smear only really noticeable when Texture is cranked
        smearDelay = DelayC.ar(cabVoice, 0.05, SinOsc.kr(0.07).range(0.001, 0.02));
		//safe ranges are between 0.001 to 0.02 seconds since anything above 20 seconds caused a noticable echo

        cabVoice   = XFade2.ar(cabVoice, smearDelay, (textureMacro * 0.3 - 0.15).clip(-0.15, 0.15));

        // Slow stereo movement
        panSig = Pan2.ar(cabVoice, LFNoise1.kr(0.1).range(movePanDepth.neg, movePanDepth));

        // Reverb (amount controlled externally using revMix and the toggle switch)
        reverbed = FreeVerb2.ar(
            panSig[0], panSig[1],
            revMix.clip(0, 1),
            revRoom.clip(0, 1),
            revDamp.clip(0, 1)
        );

        // Safety rails
        outSig = HPF.ar(reverbed, 25); //removes lowrumble
        outSig = Limiter.ar(outSig, 0.9); //no clipping can occur

        // Scope feed
        SendReply.kr(Impulse.kr(30), '/droneScope', [outSig[0]]);

        Out.ar(out, outSig * amp);
    }).add;

    s.sync;

   // Scope buffer system


    ~scopeBufferSize = 256;
    ~scopeBuffer     = FloatArray.newClear(~scopeBufferSize);
    ~scopeIndex      = 0;
    ~scopeView       = nil;

    OSCdef(\droneScope, { |msg|
        var v = msg[3].clip(-1.0, 1.0);
        ~scopeBuffer[~scopeIndex] = v;
        ~scopeIndex = (~scopeIndex + 1) % ~scopeBufferSize;
        { ~scopeView.notNil.if { ~scopeView.refresh } }.defer;
    }, '/droneScope');


	/*

s.waitForBoot({

    b = Buffer.read(s, "C:/Users/haley/OneDrive/Desktop/Workshop/Sounds/Beat.aiff");

    // SynthDef for sample playback
    SynthDef(\playBuf, { |out=0, bufnum=0, rate=1, amp=0.5|
        var sig;
        sig = PlayBuf.ar(1, bufnum, BufRateScale.kr(bufnum) * rate, doneAction:2);
        sig = sig * amp;
        Out.ar(out, sig!2);
    }).add;

    s.sync;

    // GUI
    w = Window("Sample Player", Rect(200, 200, 400, 200)).front;

    // Rate slider
    EZSlider(w, Rect(20, 20, 360, 30),
        "Rate",
        ControlSpec(0.5, 2.0, \lin, 0, 1.0),
        { |sl| ~rate = sl.value; },
        initVal: 1.0
    );

    // Amp slider
    EZSlider(w, Rect(20, 70, 360, 30),
        "Amp",
        ControlSpec(0.0, 1.0, \lin, 0, 0.5),
        { |sl| ~amp = sl.value; },
        initVal: 0.5
    );

    // Play button
    Button(w, Rect(20, 120, 80, 30))
        .states_([["Play"]])
        .action_({
            Synth(\playBuf, [\bufnum, b, \rate, ~rate ? 1, \amp, ~amp ? 0.5]);
        });

});
*/
    "Drone Generator compiled – call ~makeGUI.() when ready".postln;


    // 3) Play/Stop + Reverb Toggle + Presets


    ~engine = nil;

    ~revOn      = true;
    ~revMixVal  = 0.18;
    ~reverbToggleButton = nil;

    ~applyRev = {
        if(~engine.notNil, {
            ~engine.set(\revMix, if(~revOn, ~revMixVal, 0));
        });
        ~reverbToggleButton.notNil.if {
            ~reverbToggleButton.value = if(~revOn, 1, 0);
        };
    };

    // GUI Knob values and preset snap
    ~knobs = IdentityDictionary.new;
    ~boxes = IdentityDictionary.new;

    ~syncKnob = { |key, spec, actual|
        {
            if(~knobs.notNil and: { ~knobs[key].notNil }, {
                ~knobs[key].value = spec.unmap(actual);
            });
            if(~boxes.notNil and: { ~boxes[key].notNil }, {
                ~boxes[key].value = actual;
            });
        }.defer;
    };


    ~play = {
        if(~engine.isNil, {
            ~revMixVal = 0.15; ~revOn = true;

            ~engine = Synth(\droneEngine, [
                \amp, 0.12, \root, 55, \detune, 0.12,
                \cutoff, 1300, \rq, 0.25,
                \lfoRate, 0.07, \lfoDepth, 0.6,
                \drift, 0.01, \motion, 0.25,
                \noiseAmt, 0.02, \drive, 0.9,
                \revMix, ~revMixVal, \revRoom, 0.75, \revDamp, 0.55,
                \texture, 0.25, \move, 0.20
            ]);

            ~applyRev.();
            ">>> Drone started".postln;
        });
    };

    ~stop = {
        if(~engine.notNil, {
            ~engine.free;
            ~engine = nil;
            ">>> Drone stopped".postln;
        });
    };

    ~presetSUNN = {
        ~play.();
        ~revMixVal = 0.35; ~revOn = true;
        ~engine.set(
            \root, 55, \detune, 0.2,
            \cutoff, 900, \rq, 0.30,
            \drive, 1.5, \noiseAmt, 0.05,
            \revMix, ~revMixVal, \revRoom, 0.90, \revDamp, 0.70,
            \texture, 0.75, \move, 0.25
        );
        ~applyRev.();

        // sync GUI knobs and numeric readouts to preset values
        if(~spec01.notNil, {
            ~syncKnob.(\texture, ~spec01, 0.75);
            ~syncKnob.(\move, ~spec01, 0.25);
            ~syncKnob.(\root, ~specRootHz, 55);
            ~syncKnob.(\cutoff, ~specCutHz, 900);
            ~syncKnob.(\amp, ~specAmp, 0.12);
            ~syncKnob.(\drive, ~specDrive, 1.5);
        });
	}; //Sunn 0)) push the distortion the most between these bands. So I have set the texture parameters high which results in increase gain, noise and verb which creates a thick, dense sound. Highs aren't as important as they have a focuson the low range.

    ~presetEARTH = {
        ~play.();
        ~revMixVal = 0.12; ~revOn = true;
        ~engine.set(
            \root, 55, \detune, 0.10,
            \cutoff, 1600, \rq, 0.25,
            \drive, 0.65, \noiseAmt, 0.01,
            \revMix, ~revMixVal, \revRoom, 0.65, \revDamp, 0.55,
            \texture, 0.20, \move, 0.15
        );
        ~applyRev.();


		if(~spec01.notNil, {
            ~syncKnob.(\texture, ~spec01, 0.20);
            ~syncKnob.(\move, ~spec01, 0.15);
            ~syncKnob.(\root, ~specRootHz, 55);
            ~syncKnob.(\cutoff, ~specCutHz, 1600);
            ~syncKnob.(\amp, ~specAmp, 0.12);
            ~syncKnob.(\drive, ~specDrive, 0.65);
        });
    };
	// since Earth are considered the earliest of these types of band, they don't push as hard. They have much lower drive, and reduced modulation including the ambient noise which leads to a much drier almost lo-fi sound.

    ~presetOMJESU = {
        ~play.();
        ~revMixVal = 0.28; ~revOn = true;
        ~engine.set(
            \root, 40, \detune, 0.10,
            \cutoff, 1200, \rq, 0.30,
            \drive, 1.0, \noiseAmt, 0.05,
            \revMix, ~revMixVal, \revRoom, 0.85, \revDamp, 0.65,
            \texture, 0.55, \move, 0.35
        );
        ~applyRev.();


        if(~spec01.notNil, {
            ~syncKnob.(\texture, ~spec01, 0.55);
            ~syncKnob.(\move, ~spec01, 0.35);
            ~syncKnob.(\root, ~specRootHz, 40);
            ~syncKnob.(\cutoff, ~specCutHz, 1200);
            ~syncKnob.(\amp, ~specAmp, 0.12);
            ~syncKnob.(\drive, ~specDrive, 1.0);
        });
    };
	// OM/Jesu have my favourite combination of modulation. The changes are much slower and have longer decay, this comes off as less of an aggressive sound


    // GUI panel

/* old basic GUI code

~makeGUI_basic = {

    var w;
    var specTex, specMv, specRoot, specCut, specAmp;
    var bPlay, bStop, bSUNN, bEARTH, bOMJ;

    // Window
    w = Window("Drone Engine (Basic)", Rect(200, 200, 520, 260)).front;
    w.onClose = { ~stop.() };

    // Transport buttons
    bPlay = Button(w, Rect(10, 10, 80, 25))
        .states_([["Play"]])
        .action_({ ~play.() });

    bStop = Button(w, Rect(100, 10, 80, 25))
        .states_([["Stop"]])
        .action_({ ~stop.() });

    // Preset buttons
    bSUNN = Button(w, Rect(210, 10, 90, 25))
        .states_([["SUNN"]])
        .action_({ ~presetSUNN.() });

    bEARTH = Button(w, Rect(310, 10, 90, 25))
        .states_([["EARTH"]])
        .action_({ ~presetEARTH.() });

    bOMJ = Button(w, Rect(410, 10, 100, 25))
        .states_([["OM / JESU"]])
        .action_({ ~presetOMJESU.() });

    // ControlSpecs for parameter mapping
    specTex  = ControlSpec(0, 1, \lin, 0, 0.25);
    specMv   = ControlSpec(0, 1, \lin, 0, 0.20);
    specRoot = ControlSpec(30, 110, \exp, 0, 55, "Hz");
    specCut  = ControlSpec(200, 6000, \exp, 0, 1300, "Hz");
    specAmp  = ControlSpec(0.01, 0.35, \exp, 0, 0.12);

    // Texture slider
    EZSlider(
        w, Rect(10, 55, 500, 35),
        label: "Texture (density / gain / space)",
        controlSpec: specTex,
        action: { |ez|
            if(~engine.notNil, { ~engine.set(\texture, ez.value) });
        },
        initVal: 0.25,
        labelWidth: 190,
        numberWidth: 60
    );

    // Move slider
    EZSlider(
        w, Rect(10, 95, 500, 35),
        label: "Move (bloom / instability)",
        controlSpec: specMv,
        action: { |ez|
            if(~engine.notNil, { ~engine.set(\move, ez.value) });
        },
        initVal: 0.20,
        labelWidth: 190,
        numberWidth: 60
    );

    // Root frequency slider
    EZSlider(
        w, Rect(10, 135, 500, 35),
        label: "Root",
        controlSpec: specRoot,
        action: { |ez|
            if(~engine.notNil, { ~engine.set(\root, ez.value) });
        },
        initVal: 55,
        labelWidth: 190,
        numberWidth: 60
    );

    // Cutoff slider
    EZSlider(
        w, Rect(10, 175, 500, 35),
        label: "Cutoff",
        controlSpec: specCut,
        action: { |ez|
            if(~engine.notNil, { ~engine.set(\cutoff, ez.value) });
        },
        initVal: 1300,
        labelWidth: 190,
        numberWidth: 60
    );

    // Amp slider
    EZSlider(
        w, Rect(10, 215, 500, 35),
        label: "Amp",
        controlSpec: specAmp,
        action: { |ez|
            if(~engine.notNil, { ~engine.set(\amp, ez.value) });
        },
        initVal: 0.12,
        labelWidth: 190,
        numberWidth: 60
    );

    w.front;
};

// Define colors
~bgColor = Color.fromHexString("#1E1E1E");
~panelColor = Color.fromHexString("#2D2D2D");
~textColor = Color.fromHexString("#E0E0E0");
~accentColor = Color.fromHexString("#FF5733");
~sliderColor = Color.fromHexString("#4CAF50");

// GUI Window
w = Window("Sound and Music GUI", Rect(200, 200, 500, 300));
w.background = ~bgColor;

// Title Label
StaticText(w, Rect(20, 10, 460, 30))
    .string_("Sound & Music Programming GUI")
    .font_(Font("Helvetica", 18))
    .stringColor_(~textColor)
    .align_(\center);

// Panel Background
CompositeView(w, Rect(20, 50, 460, 200))
    .background_(~panelColor);

// A button style test
b = Button(w, Rect(20, 260, 120, 30))
    .states_([["ON", ~textColor, ~accentColor], ["OFF", ~textColor, Color.gray]])
    .action_({|but| but.value.postln; });

w.front;*/
    ~guiWin = nil;

    ~makeGUI = {
        var panelWin, panelFace, panelTitle, powerLED;
        var powerButton, stopButton, sunnButton, earthButton, omJesuButton;
		var legendPanel, legendText;
        var makeParamKnob, textureKnob, moveKnob, rootKnob, cutoffKnob, ampKnob, driveKnob;
		var spec01, specRootHz, specCutHz, specAmp, specDrive;
        var outputMeter, meterUpdateTask;
        var winW = 760, winH = 460;

        ~guiWin.notNil.if { ~guiWin.close };

        panelWin = Window("DRONE GENERATOR AMPLIFIER", Rect(200, 200, winW, winH));
        ~guiWin = panelWin;

        panelWin.background_(Color(0.12, 0.12, 0.12));
        panelWin.onClose = {
            meterUpdateTask.stop;
            ~stop.();
        };

        panelFace = CompositeView(panelWin, Rect(0, 0, winW, winH));

		// legend panel
    legendPanel = CompositeView(panelFace, Rect(20, 90, 120, 260))
        .background_(Color(0.08, 0.08, 0.08));

    // border
    UserView(legendPanel, Rect(0, 0, 120, 260))
    .drawFunc_({
        Pen.strokeColor = Color.grey(0.25);
        Pen.width = 1;
        Pen.strokeRect(
            Rect(
                0.5, 0.5,
                legendPanel.bounds.width - 1,
                legendPanel.bounds.height - 1
            )
        );
    });

    StaticText(legendPanel, Rect(10, 8, 100, 20))
        .string_("LEGEND")
        .font_(Font("Arial", 12, true))
        .stringColor_(Color.grey(0.9));

    legendText = StaticText(legendPanel, Rect(10, 32, 100, 220))
        .string_(
            "TEXTURE: density / hiss / saturation / space\n"
            "MOVE: drift + bloom + stereo motion\n"
            "ROOT: base pitch\n"
            "TONE: filter cutoff (brightness)\n"
            "MASTER: overall level\n"
            "DRIVE: saturation/distortion amount\n\n"
            "Tip: Use presets as starting points,\n"
            "then make adjustments with Texture + Move controls."
        )
        .font_(Font("Arial", 9))
        .stringColor_(Color.grey(0.85))
        .align_(\left);

        panelTitle = StaticText(panelFace, Rect(16, 10, 730, 24))
            .string_("Drone Generator Amplifier")
            .font_(Font("Arial", 16, true))
            .stringColor_(Color(0.92, 0.92, 0.92));

        powerLED = UserView(panelFace, Rect(18, 46, 16, 16)).drawFunc_({
            Pen.fillColor = if(~engine.isNil, Color.red(0.3), Color.green(0.85));
            Pen.addOval(Rect(0,0,16,16));
            Pen.fill;
        });

        powerButton = Button(panelFace, Rect(42, 42, 110, 24))
            .states_([["POWER", Color.white, Color.grey(0.4)]])
            .action_({
                if(~engine.isNil, { ~play.() }, { ~stop.() });
                powerLED.refresh;
            });

        stopButton = Button(panelFace, Rect(160, 42, 70, 24))
            .states_([["STOP", Color.white, Color.red(0.4)]])
            .action_({ ~stop.(); powerLED.refresh });

        sunnButton  = Button(panelFace, Rect(250, 42, 90, 24)).states_([["SUNN"]]).action_({ ~presetSUNN.();  powerLED.refresh });
        earthButton = Button(panelFace, Rect(348, 42, 90, 24)).states_([["EARTH"]]).action_({ ~presetEARTH.(); powerLED.refresh });
        omJesuButton = Button(panelFace, Rect(446, 42, 120, 24)).states_([["OM / JESU"]]).action_({ ~presetOMJESU.(); powerLED.refresh });

        // Reverb toggle button
        ~reverbToggleButton = Button(panelFace, Rect(580, 42, 160, 24))
            .states_([
                ["REVERB OFF", Color.white, Color.grey(0.3)],
                ["REVERB ON",  Color.black, Color.white]
            ])
            .value_(1)
            .action_({ |bt| ~revOn = (bt.value == 1); ~applyRev.() });

        // label + knob with mapping
        makeParamKnob = { |parent, x, y, label, initKnobVal, spec, param, key|
            var knob, box;

            StaticText(parent, Rect(x, y, 170, 18))
                .string_(label)
                .font_(Font("Arial", 10, true))
                .stringColor_(Color.grey(0.9))
                .align_(\center);

            knob = Knob(parent, Rect(x+60, y+22, 40, 40))
                .value_(initKnobVal);

            // numeric values display
            box = NumberBox(parent, Rect(x+110, y+30, 70, 24))
                .decimals_(3);
            box.value = spec.map(initKnobVal);

            knob.action_({ |kb|
                var mapped = spec.map(kb.value);
                box.value = mapped;
                ~engine.notNil.if { ~engine.set(param, mapped) };
            });

            // store values so presets can snap GUI positions
            ~knobs[key] = knob;
            ~boxes[key] = box;

            knob
        };

        // specs
        spec01     = ControlSpec(0, 1, \lin);
		specRootHz = ControlSpec(30, 110, \exp);
		specCutHz  = ControlSpec(200, 6000, \exp);
		specAmp    = ControlSpec(0.01, 0.6, \exp);
		specDrive  = ControlSpec(0.2, 4.0, \exp);

        // stored the specs globally rather than locally so it can sync to the knob positioning
        ~spec01     = spec01;
        ~specRootHz = specRootHz;
        ~specCutHz  = specCutHz;
        ~specAmp    = specAmp;
        ~specDrive  = specDrive;

        // Top row
		textureKnob = makeParamKnob.(panelFace, 150,  95, "TEXTURE (GAIN / SPACE)", 0.25, spec01, \texture, \texture);
		moveKnob    = makeParamKnob.(panelFace, 330,  95, "MOVE (BLOOM / MOTION)", 0.20, spec01, \move,    \move);
		rootKnob    = makeParamKnob.(panelFace, 510,  95, "ROOT (Hz)",             0.45, specRootHz, \root, \root);

        // Bottom row
        cutoffKnob  = makeParamKnob.(panelFace, 150, 170, "TONE (CUTOFF)",         0.55, specCutHz, \cutoff, \cutoff);
        ampKnob     = makeParamKnob.(panelFace, 330, 170, "MASTER (AMP)",          0.45, specAmp, \amp, \amp);
        driveKnob   = makeParamKnob.(panelFace, 510, 170, "DRIVE",                 0.45, specDrive, \drive, \drive);

        // Wave scope
        StaticText(panelFace, Rect(580, 240, 160, 18))
            .string_("WAVE")
            .font_(Font("Arial", 10, true))
            .stringColor_(Color.grey(0.9))
            .align_(\center);

        ~scopeView = UserView(panelFace, Rect(580, 260, 160, 110))
            .background_(Color.black(alpha: 0.2))
            .drawFunc_({
                var width = 160, height = 110;

                Pen.strokeColor = Color.grey(0.3);
                Pen.strokeRect(Rect(0,0,width,height));

                Pen.strokeColor = Color.cyan(0.85);
                Pen.width = 1.2;
                Pen.moveTo(0 @ (height*0.5));

                ~scopeBufferSize.do { |i|
                    var idx = (~scopeIndex + i) % ~scopeBufferSize;
                    var x = i / (~scopeBufferSize - 1) * width;
                    var y = height*0.5 - (~scopeBuffer[idx] * height*0.45);
                    Pen.lineTo(x @ y);
                };
                Pen.stroke;
            });

        // Output meter
        StaticText(panelFace, Rect(20, 400, 120, 18))
            .string_("OUTPUT")
            .font_(Font("Arial", 10, true))
            .stringColor_(Color.grey(0.9));

        outputMeter = LevelIndicator(panelFace, Rect(20, 420, 720, 16))
            .warning_(0.75)
            .critical_(0.92)
            .background_(Color(0.08,0.08,0.08));

        meterUpdateTask = Routine({
            var peak = 0;
            loop {
                if(~engine.isNil, {
                    peak = peak * 0.92;
                }, {
                    peak = ~scopeBuffer.abs.maxItem;
                    peak = peak + (peak * 0.3.rand);
                });
                outputMeter.value = peak.clip(0, 1);
                0.05.wait;
            }
        }).play(AppClock);

        panelWin.front;
    };

    "run ~makeGUI.()".postln;
	~makeGUI.();
});
)
