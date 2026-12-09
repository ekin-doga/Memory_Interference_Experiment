function [cfg] = get_cfg(participant_id)

% GET_CFG - Returns experiment configuration for the new experiment
%
% DESIGN:

%
% USAGE:
%   cfg = get_cfg(participant_id)
%   cfg = get_cfg()   % uses default seed (for testing)

%% Paths (derived from this file's location - portable)
this_file = mfilename('fullpath');
functions_dir = fileparts(this_file);
cfg.experiment_root = fileparts(functions_dir);  % Parent of Functions/

cfg.stimuli_dir       = fullfile(cfg.experiment_root, 'Stimuli');
cfg.participants_dir  = fullfile(cfg.experiment_root, 'Participants');

%% Experiment settings

cfg.repeat      = 8;      % blocks per condition: each target is shown this many times

% Conditions alternate in runs of this many blocks, e.g. repeat = 10 and
% blocks_per_switch = 2: H H L L H H L L ... (20 blocks; odd subj_id starts
% with high, even with low). Must divide repeat. blocks_per_switch = repeat
% gives all blocks of one condition, then all of the other.
cfg.blocks_per_switch = 4;   % -> H H H H L L L L ... (16 blocks), "half done" break after block 8

% TESTING ONLY: show at most this many images per block ([] = all 150).
% Set back to [] for the real experiment!
cfg.max_images_per_block = [];

%% Timing
cfg.stim_dur  = 0.500;              % stimulus duration (s)
cfg.ISI_vals  = [1.000, 1.100, 1.200];  % possible ISI durations (s), sampled randomly per trial
                                        % (min onset-to-onset 1.5 s: room for time-frequency padding)
cfg.block_start_fix = 1.500;        % fixation before the first image of a block (s): after the key
                                    % press that ends the break (also after a resume)

%% Attention check (Day 1 encoding): catch images
% A few flower images are mixed into every encoding block; participants press
% space whenever they see a flower. Same flowers, same number per block in
% both conditions. Catch trials are never the first or last trial of a block,
% never back to back, and spread evenly over the block (one per segment).
cfg.catch.dir       = fullfile(cfg.stimuli_dir, 'Catch');
cfg.catch.files     = {'flower_01b.jpg', 'flower_14s.jpg', 'flower_16s.jpg', 'flower_19s.jpg'};
cfg.catch.per_image = 1;       % times each flower is shown per block (1 -> 4 catch trials per block)
cfg.catch.rt_window = [0.150, 2.000];   % a space press this long after catch onset (s) counts as a hit;
                                        % any other press is a false alarm
cfg.catch.isi       = 1.500;   % ISI after a flower (s), instead of ISI_vals: more time for the
                               % space press (and its EEG artefacts) before the next image

%% Display
cfg.refresh_hz      = 120;   % refresh rate of the session (Hz), e.g. 120 or 60.
                             % The script does NOT change the rate: set the display to it
                             % in the operating system (Linux display settings or xrandr)
                             % before the session. Fullscreen stops if the screen runs at
                             % another rate; windowed tests only warn. [] = no check.
                             % All timings are in seconds and fit whole frames at 60 and 120 Hz.
cfg.vdist           = 88;    % viewing distance (cm), EEG lab
cfg.screen_width_cm = 52.7;  % physical width of the visible screen area (cm), measured on the ViewPixx (1920x1080);
                             % [] = ask the system (often wrong, so measure it
                             % and fill it in for the EEG setup)

% Sizes in degrees of visual angle (converted to pixels at runtime)
cfg.img_size_deg  = 5;       % image width/height (images are square)
cfg.catch.example_size_deg = 3;  % flowers on the start/break screens only (in the blocks they are img_size_deg)
cfg.catch.example_gap_deg  = 1;  % space between the last text line and the flowers on those screens
cfg.fix_size_deg  = 0.6;     % fixation point diameter (Thaler et al., 2013:
                             % 0.6 deg outer circle, 0.2 deg centre dot)
cfg.fix_color     = [0 0 0]; % fixation point color (0-1 range), black
cfg.bg_rgb        = [128 128 128];  % background gray, 0-255 (integers, so the
                             % display shows exactly this value; white/2 = 127.5 had to be rounded)

%% Day 1 encoding: text shown to participants (German)
% \n = new line. block_break_text gets the block number and the number of
% blocks in the session (the two %d). The flowers are drawn under the start and break
% screens automatically (show_text_with_catch).
cfg.enc.loading_text = 'Bilder werden geladen...';
cfg.enc.catch_text = 'Wenn Sie eines dieser BLUMEN-Bilder sehen, drücken Sie die LEERTASTE.';
cfg.enc.instruction_text = ['Bitte schauen Sie sich die nacheinander gezeigten Bilder aufmerksam an\n' ...
    'und drücken Sie die LEERTASTE, wenn ein BLUMEN-Bild erscheint.\n\n' ...
    'Halten Sie den Blick auf den schwarzen Punkt in der Bildschirmmitte\n' ...
    'und versuchen Sie, nicht zu blinzeln, während ein Bild gezeigt wird.\n\n' ...
    'Drücken Sie die LEERTASTE, um zu beginnen.'];          % only space works here (checks the key queue, wait_space_queue)
cfg.enc.block_break_text = ['Pause\n\nBlock %d von %d geschafft.\n\n' ...
    cfg.enc.catch_text '\n\n' ...
    'Drücken Sie eine beliebige Taste, um fortzufahren.'];
cfg.enc.half_break_text = ['Pause\n\nDie Hälfte des Experiments ist geschafft!\n' ...
    'Machen Sie eine kurze Pause.\n\n' ...
    cfg.enc.catch_text '\n\n' ...
    'Drücken Sie eine beliebige Taste, wenn Sie bereit sind, weiterzumachen.'];   % instead of block_break_text after the middle block
cfg.enc.resume_text =['Das Experiment wurde unterbrochen.\n' ...
    'Es wird dort fortgesetzt, wo es aufgehört hat.\n\n' ...
    cfg.enc.catch_text '\n\n' ...
    'Drücken Sie die LEERTASTE, um fortzufahren.'];        % shown instead of instruction_text when resuming (space only)
cfg.enc.end_text = 'Fertig! Vielen Dank.';

%% Day 2 memory test (run_memory)
cfg.mem.img_dur     = 0.500;   % each of the two images (s)
cfg.mem.isi         = 1.000;   % fixation between image 1 and image 2 (s)
cfg.mem.iti         = 1.000;   % fixation before image 1 of each trial (s)
cfg.mem.csv_every   = 10;      % rewrite the results CSV every this many trials (the .mat is saved after every trial)

% Key names (KbName); changed here, translated to key codes below
cfg.mem.choice_keys = {'f', 'j'};                 % LEFT label, RIGHT label of the choice screen
% The response mapping changes from trial to trial (mseq.first_side, made in
% create_memory_sequence): "first image" is on the left (F) or on the right (J).
% The participant sees the mapping only on the choice screen, so no response
% hand can be prepared during the images (EEG).

% Choice screen layout (degrees of visual angle)
cfg.mem.choice_label_offset_deg    = 4;   % horizontal distance of each label's centre from the screen centre
cfg.mem.choice_question_offset_deg = 3;   % question this far above the screen centre (labels at the centre)

% Text shown to participants (German)
cfg.mem.instruction_text = ['Gedächtnistest\n\n' ...
    'In jedem Durchgang sehen Sie nacheinander zwei Bilder derselben Art von Objekt\n' ...
    '(zum Beispiel zwei verschiedene Stühle).\n' ...
    'Eines davon haben Sie in der ersten Sitzung gesehen, das andere ist neu.\n' ...
    'Ihre Aufgabe: Entscheiden Sie, welches der beiden Bilder Sie schon gesehen haben.\n\n' ...
    'Wählen Sie nach dem zweiten Bild mit F oder J,\n' ...
    'ob Sie das "erste Bild" oder das "zweite Bild" schon einmal gesehen haben.\n' ...
    'Welche Taste zum ersten und welche zum zweiten Bild gehört,\n' ...
    'wechselt von Durchgang zu Durchgang.\n' ...
    'Die Zuordnung steht jedes Mal auf dem Antwortbildschirm.\n' ...
    'Bitte achten Sie genau darauf.\n\n' ...
    'Bitte antworten Sie so genau und so schnell wie möglich.\n\n' ...
    'Halten Sie den Blick auf den schwarzen Punkt in der Bildschirmmitte\n' ...
    'und versuchen Sie, nicht zu blinzeln, während ein Bild gezeigt wird.\n' ...
    'Am besten blinzeln Sie, während die Frage auf dem Bildschirm steht.\n\n' ...
    'Drücken Sie eine beliebige Taste, um zu beginnen.'];
cfg.mem.choice_question = 'Welches Bild haben Sie schon einmal gesehen?';
cfg.mem.choice_labels   = {'erstes Bild', 'zweites Bild'};   % drawn left/right by first_side;
                                                             % the key (F/J) is shown under each label
cfg.mem.part_break_text = ['Pause\n\nDer erste Teil ist geschafft.\n\n' ...
    'Drücken Sie eine beliebige Taste,\n' ...
    'um mit dem zweiten Teil fortzufahren.'];
cfg.mem.resume_text = ['Der Gedächtnistest wurde unterbrochen.\n' ...
    'Er wird dort fortgesetzt, wo er aufgehört hat.\n\n' ...
    'Drücken Sie eine beliebige Taste,\n' ...
    'um die Anleitung noch einmal zu sehen.'];   % shown before instruction_text when resuming
cfg.mem.loading_text = 'Bilder werden geladen...';
cfg.mem.end_text     = 'Fertig! Vielen Dank.';

%% EEG triggers (ViewPixx pixel mode -> BioSemi)
% The ViewPixx sends the colour of the top-left pixel to the EEG on EVERY
% frame. All flips go through flip_trig, which draws that pixel (black = 0
% when there is no trigger) and resets it to 0 one frame after a code, so the
% trigger lines always go 0 -> code -> 0.
% Codes are defined HERE ONLY. get_cfg checks them and writes them to
% trigger_codes.txt (cfg.triggers.codes_file), the reference for the analysis.
%
% Bit scheme (8 bits, 1-255; project note "More on triggers"):
%   128 = image onset    64 = block start    16 = fixation onset    (space presses: no trigger)
%   Image onsets (same codes on both days): 128 + category number (1-9, bits 1-8),
%     +32 if the image is not a target: foil (Day 2), or the catch flower (Day 1, 160)
%     -> target 129-137, foil 161-169, flower 160. First/second image of a
%        Day 2 pair follows from the order; condition from block start / fixation.
%     1 = high interference, 2 = low interference (with 64 or 16)
%   8-15 (00001xxx) = other events: experiment start/end/resume, block end,
%                     Day 2 choice screen
% Never use 0 (= no trigger).
cfg.triggers.enabled = true;   % false = pixel always black (testing without EEG)

cfg.triggers.experiment_start  = 8;    % start screen (after the EEG recording is confirmed)
cfg.triggers.experiment_end    = 9;    % end screen
cfg.triggers.block_end         = 10;   % after the last ISI of a block
cfg.triggers.experiment_resume = 11;   % resume screen, instead of experiment_start
cfg.triggers.block_start = struct('high',  65, 'low',  66);  % fixation before the first image of a block
cfg.triggers.category_names = {'Animals', 'Clothing_Accessories', 'Electronic_device_Appliance', ...
    'Fruit_Veggies', 'Furniture_Home_decor', 'Kitchenware', 'Musical_Instruments', ...
    'Tools', 'Vehicles'};      % category number = position here (1-9); names as in stimuli_list.csv
cfg.triggers.target_base = 128;    % target image onset = 128 + category number (129-137), both days
cfg.triggers.foil_base   = 160;    % foil image onset (Day 2) = 160 + category number (161-169)
cfg.triggers.catch_image = 160;    % catch (flower) image onset (Day 1), both conditions
cfg.triggers.fixation    = struct('high',  17, 'low',  18);  % fixation onset (Day 1: image offset; Day 2: ITI and ISI)
% Day 2 memory test: all codes above (on Day 2 the first ITI of a block sends
% block_start instead of fixation), plus:
cfg.triggers.mem_choice_screen = 12;   % "first or second?" (= image 2 offset)

cfg.triggers.codes_file = fullfile(cfg.experiment_root, 'trigger_codes.txt');
write_trigger_codes(cfg);      % checks the codes (1-255, unique) and writes the file

%% Response keys
if exist('KbName', 'file')                 % Psychtoolbox installed
    KbName('UnifyKeyNames');               % same key names on Mac, Windows and Linux
    cfg.keys.Quit     = KbName('ESCAPE');
    cfg.keys.respond  = KbName('space');  % press space when a catch image (flower) appears
    cfg.keys.choice   = KbName(cfg.mem.choice_keys);
else                                       % no Psychtoolbox: settings and sequences still work,
    cfg.keys.Quit     = NaN;               % presenting (run_encoding / run_memory) does not
    cfg.keys.respond  = NaN;
    cfg.keys.choice   = nan(1, numel(cfg.mem.choice_keys));
    warning('Psychtoolbox not found: key codes set to NaN. You can build sequences, but not run the experiment.');
end

cfg.deviceIndex = [];


%% Stimuli list



