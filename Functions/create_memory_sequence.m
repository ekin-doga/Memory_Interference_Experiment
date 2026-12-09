function mseq = create_memory_sequence(stim_list, cfg, subj_id)
% CREATE_MEMORY_SEQUENCE - Day 2 2AFC test trials for one participant
%
% One trial per target-foil pair: the target and the foil of the same
% concept with the same 'pair' number (from the participant's stimulus
% list) are shown one after the other, and the participant chooses which
% one they saw on Day 1.
%
%   - The two conditions are tested in separate blocks, in the same order
%     as at encoding (condition_order: odd subj_id high first, even low first).
%   - Trial order within a block is random.
%   - The target comes first in exactly half of the trials of each block
%     (75 of 150), randomly assigned.
%   - Response mapping changes from trial to trial: the choice screen shows
%     "first image" on the left (key F) or on the right (key J), given by
%     first_side. Balanced within each block and crossed with target_first
%     (37/38 of the target-first trials and 38/37 of the others have
%     "first" on the left, 75 of 150 in all). The participant only learns
%     the mapping at the choice screen, so no response hand can be prepared
%     during the images (EEG). first_side uses its own random stream (seed
%     1000 + subj_id), so the trial order and first/second images are the
%     same as before first_side was added.
%
% If cfg.max_images_per_block is set (test mode), each block is cut to that
% many trials (the 50/50 balances are then only approximate).
%
% INPUTS:
%   stim_list - participant's list (Stimulus_lists/stimuli_sub-XXX.csv)
%   cfg       - config from get_cfg
%   subj_id   - participant number (seed: subj_id + 2; first_side: 1000 + subj_id)
%
% OUTPUT:
%   mseq - table, one row per trial: trial, block, condition, trial_in_block,
%          category, subcategory, pair, target_id, foil_id, target_exemplar,
%          foil_exemplar, target_first, first_id, second_id, first_path,
%          second_path, correct_choice (1 = first image, 2 = second image),
%          first_side ('left' = "first image" label on the left, key F;
%          'right' = on the right, key J), correct_key (1 = F/left, 2 = J/right)

rng(subj_id + 2);   % separate from the encoding order (subj_id + 1)
% response sides: own stream, so they do not change the draws of the trial order
side_rs = RandStream('mt19937ar', 'Seed', 1000 + subj_id);

cond_order = condition_order(subj_id);
blocks = cell(numel(cond_order), 1);

for b = 1:numel(cond_order)
    cond = cond_order{b};
    in_c = strcmp(stim_list.condition, cond);
    T = stim_list(in_c & strcmp(stim_list.role, 'target'), :);
    F = stim_list(in_c & strcmp(stim_list.role, 'foil'), :);

    % match every target with the foil of the same concept and pair number
    key_T = compose("%s#%d", string(T.subcategory), T.pair);
    key_F = compose("%s#%d", string(F.subcategory), F.pair);
    [found, loc] = ismember(key_T, key_F);
    if ~all(found) || numel(unique(loc)) ~= height(T) || height(F) ~= height(T)
        error('Targets and foils of the %s condition do not form complete pairs.', cond);
    end
    F = F(loc, :);

    % random trial order; target first in exactly half of the trials
    n = height(T);
    p = randperm(n);
    T = T(p, :);
    F = F(p, :);
    target_first = false(n, 1);
    target_first(randperm(n, floor(n / 2))) = true;

    % "first image" label on the left in half of the target-first trials and
    % half of the others (floor for one group, ceil for the other, so the
    % block total is also half when both groups are odd)
    first_left = false(n, 1);
    idx = find(target_first);
    first_left(idx(randperm(side_rs, numel(idx), floor(numel(idx) / 2)))) = true;
    idx = find(~target_first);
    first_left(idx(randperm(side_rs, numel(idx), ceil(numel(idx) / 2)))) = true;

    % test mode: fewer trials
    if ~isempty(cfg.max_images_per_block)
        n = min(cfg.max_images_per_block, n);
        T = T(1:n, :);  F = F(1:n, :);  target_first = target_first(1:n);
        first_left = first_left(1:n);
    end

    blk = table();
    blk.block           = repmat(b, n, 1);
    blk.condition       = repmat({cond}, n, 1);
    blk.trial_in_block  = (1:n)';
    blk.category        = T.category;
    blk.subcategory     = T.subcategory;
    blk.pair            = T.pair;
    blk.target_id       = T.image_id;
    blk.foil_id         = F.image_id;
    blk.target_exemplar = T.exemplar;
    blk.foil_exemplar   = F.exemplar;
    blk.target_first    = target_first;

    blk.first_id    = T.image_id;   blk.first_id(~target_first)    = F.image_id(~target_first);
    blk.second_id   = F.image_id;   blk.second_id(~target_first)   = T.image_id(~target_first);
    blk.first_path  = T.path;       blk.first_path(~target_first)  = F.path(~target_first);
    blk.second_path = F.path;       blk.second_path(~target_first) = T.path(~target_first);
    blk.correct_choice = 2 - double(target_first);     % 1 = first image, 2 = second image

    blk.first_side = repmat({'right'}, n, 1);
    blk.first_side(first_left) = {'left'};
    % key for the correct answer: the side its label is on (1 = F/left, 2 = J/right)
    blk.correct_key = blk.correct_choice;
    blk.correct_key(~first_left) = 3 - blk.correct_choice(~first_left);

    blocks{b} = blk;
end

mseq = vertcat(blocks{:});
mseq.trial = (1:height(mseq))';
mseq = movevars(mseq, 'trial', 'Before', 1);

fprintf('Memory test: %s first, then %s; %d trials (%d target-first, %d with "first" on the left)\n', ...
    cond_order{1}, cond_order{2}, height(mseq), sum(mseq.target_first), sum(strcmp(mseq.first_side, 'left')));
if ~isempty(cfg.max_images_per_block)
    warning('TEST MODE: memory blocks are capped at %d trials (cfg.max_images_per_block).', cfg.max_images_per_block);
end
end
