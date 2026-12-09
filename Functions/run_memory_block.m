function mseq = run_memory_block(E, mseq, b)
% RUN_MEMORY_BLOCK - Runs all 2AFC trials of memory block b
%
% Each trial:
%   fixation (cfg.mem.iti)
%   -> image 1 (cfg.mem.img_dur) -> fixation (cfg.mem.isi)
%   -> image 2 (cfg.mem.img_dur) -> fixation (cfg.mem.isi)
%   -> choice screen: "first or second?", no time limit
% The fixation after image 2 keeps the image-2 EEG epoch free of the choice
% screen (same length as the fixation between the images).
%
% Choice screen: the question above the centre, and the labels "erstes Bild"
% and "zweites Bild" left and right of the centre with the key under each
% (F = left, J = right; cfg.mem.choice_keys). Which label is on the left
% changes per trial (mseq.first_side), so the response hand is only known
% once the choice screen appears. Saved per trial: key (1 = F/left,
% 2 = J/right), choice (1 = first image, 2 = second image, from key and
% first_side), correct (choice == correct_choice).
%
% No breaks within a block (run_memory shows one break between the two
% conditions). Results are saved to E.results_file (.mat) after every trial,
% so an ESC loses at most the current trial. The results CSV (E.results_csv)
% is rewritten every cfg.mem.csv_every completed trials and at the end of the
% block. Trials that already have a choice (when resuming) are skipped.
%
% INPUTS:
%   E    - struct from run_memory (win, scr, cfg, tex1, tex2, img_rect, ...)
%   mseq - memory sequence (from create_memory_sequence)
%   b    - block number
%
% EEG triggers (codes in get_cfg, cfg.triggers; every flip goes through
% flip_trig, so each code is followed by 0 one frame later):
%   mseq.trig_iti         ITI fixation (block_start for the first trial of the block)
%   mseq.trig_image1/2    image onsets (target 128 / foil 160 + category number)
%   mseq.trig_isi         fixation between the images
%   mseq.trig_fix2        fixation after image 2 (= image 2 offset)
%   mseq.trig_choice      choice screen (end of the fixation after image 2)
%   (columns made by add_triggers_memory; the first trial after a resume
%   sends block_start instead of trig_iti)
%   block_end             fixation after the last trial
% Key presses send no trigger (their times are in choice_rt).

cfg  = E.cfg;
m    = cfg.mem;
win  = E.win;
ifi  = E.scr.ifi;
trials = find(mseq.block == b & isnan(mseq.choice))';   % trials not done yet

% for the progress print: condition 1 or 2 (order for this participant)
in_block = find(mseq.block == b);
part     = 1 + ~strcmp(mseq.condition{in_block(1)}, mseq.condition{1});
n_trials = numel(in_block);
outcome  = {'wrong', 'correct'};
cond     = mseq.condition{in_block(1)};     % 'high' or 'low'
tr       = cfg.triggers;

% choice screen layout: a rect around each label position, text centred in it
ppd   = E.scr.pixperdeg;
cx    = E.scr.center_X;
cy    = E.scr.center_Y;
win_rect = Screen('Rect', win);
lab_dx   = m.choice_label_offset_deg * ppd;
lab_rect = {[cx - 2*lab_dx, cy - 2*ppd, cx,            cy + 2*ppd], ...   % left label
            [cx,            cy - 2*ppd, cx + 2*lab_dx, cy + 2*ppd]};      % right label
q_rect   = [win_rect(1), cy - m.choice_question_offset_deg * ppd - ppd, ...
            win_rect(3), cy - m.choice_question_offset_deg * ppd + ppd];
key_name = upper(m.choice_keys);           % 'F' (left), 'J' (right)

for k = 1:numel(trials)
    t = trials(k);
    trigger_log('context', b, mseq.trial(t));
    % fixation (inter-trial interval)
    E.draw_fix();
    % (first trial of this run of the block: block_start, also when resuming)
    if k == 1
        vbl = flip_trig(win, cfg, tr.block_start.(cond));
    else
        vbl = flip_trig(win, cfg, mseq.trig_iti(t));
    end

    % image 1
    Screen('DrawTexture', win, E.tex1(t), [], E.img_rect);
    mseq.onset1(t) = flip_trig(win, cfg, mseq.trig_image1(t), vbl + m.iti - ifi/2);

    % fixation between the images
    E.draw_fix();
    mseq.offset1(t) = flip_trig(win, cfg, mseq.trig_isi(t), mseq.onset1(t) + m.img_dur - ifi/2);

    % image 2
    Screen('DrawTexture', win, E.tex2(t), [], E.img_rect);
    mseq.onset2(t) = flip_trig(win, cfg, mseq.trig_image2(t), mseq.offset1(t) + m.isi - ifi/2);

    % fixation after image 2 (same duration as between the images)
    E.draw_fix();
    mseq.offset2(t) = flip_trig(win, cfg, mseq.trig_fix2(t), mseq.onset2(t) + m.img_dur - ifi/2);

    % choice screen: labels on the sides given by first_side
    first_left = strcmp(mseq.first_side{t}, 'left');
    if first_left
        side_label = m.choice_labels;              % {left, right}
    else
        side_label = m.choice_labels([2 1]);
    end
    DrawFormattedText(win, m.choice_question, 'center', 'center', 0, [], [], [], [], [], q_rect);
    for s = 1:2
        DrawFormattedText(win, sprintf('%s\n\n%s', side_label{s}, key_name{s}), ...
            'center', 'center', 0, [], [], [], [], [], lab_rect{s});
    end
    mseq.choice_onset(t) = flip_trig(win, cfg, mseq.trig_choice(t), mseq.offset2(t) + m.isi - ifi/2);

    [key, t_key] = wait_for_keys(cfg, cfg.keys.choice);   % 1 = F (left), 2 = J (right)
    if first_left
        choice = key;                              % left = first image
    else
        choice = 3 - key;                          % left = second image
    end
    mseq.key(t)       = key;
    mseq.choice(t)    = choice;                    % 1 = first image, 2 = second image
    mseq.choice_rt(t) = t_key - mseq.choice_onset(t);
    mseq.correct(t)   = double(choice == mseq.correct_choice(t));

    save_results(E, mseq);

    % progress print (command window)
    fprintf('Memory | condition %d (%s) | trial %d/%d | %s\n', ...
        part, mseq.condition{t}, mseq.trial_in_block(t), n_trials, ...
        outcome{mseq.correct(t) + 1});

    % CSV every cfg.mem.csv_every completed trials (counted over the session,
    % so the rhythm continues after a resume); written after the choice,
    % before the next trial starts, so it does not affect timing
    if mod(sum(~isnan(mseq.choice)), m.csv_every) == 0
        writetable(mseq, E.results_csv);
    end
end

% fixation after the last trial
E.draw_fix();
trigger_log('context', b, NaN);
flip_trig(win, cfg, tr.block_end);
trigger_log('flush');

all_trials = find(mseq.block == b);
acc = mean(mseq.correct(all_trials));
fprintf('Memory block %d (%s) done: %d trials, %.0f%% correct, median choice RT %.2f s\n', ...
    b, mseq.condition{all_trials(1)}, numel(all_trials), 100 * acc, median(mseq.choice_rt(all_trials)));
writetable(mseq, E.results_csv);   % CSV with everything so far, at the break
end


function save_results(E, mseq)
cfg = E.cfg;  scr = E.scr;  stim_list = E.stim_list; %#ok<NASGU>
subj_id = mseq.subj_id(1);  session_date = mseq.session_date{1}; %#ok<NASGU>
save(E.results_file, 'mseq', 'cfg', 'scr', 'stim_list', 'subj_id', 'session_date');
trigger_log('flush');   % trigger log CSV: codes sent so far
end
