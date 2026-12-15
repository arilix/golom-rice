%% TUGAS INDIVIDU 3 - Implementasi dan Pengumpulan Data Experimen
%  Golomb-Rice Coding pada Kompresi Citra (Prediktor + Zigzag + Rice Adaptif)
%  Nama: Muchammad Noor Arifin | NIM: 101102400037 | Kelas: CE-07-02
%
%  Versi MATLAB dari notebook Python (Tugas3_Implementasi_Golomb-Rice.ipynb).
%  Tanpa toolbox tambahan (imread/imwrite, table, readcell: MATLAB R2019a+).
%  Letakkan file ini di folder yang sama dengan folder  dataset/  dan
%  dataset_percobaan/ (dibuat oleh notebook Python), lalu jalankan (F5).
%  Fungsi lokal ada di bagian bawah file (butuh R2016b+).
%
%  Keluaran:  hasil/tabel_hasil_matlab.csv           (Eksperimen A, B, C)
%             hasil/tabel_20_percobaan_matlab.csv    (Eksperimen E, tiap run)
%             hasil/tabel_20_percobaan_ringkasan_matlab.csv
%             hasil/gambar_matlab_*.png

clear; clc; close all;

%% 1. Konfigurasi eksperimen
cfg.QMAX = 7;        % q > QMAX -> kode escape
cfg.EB   = 9;        % bit nilai pada escape (n maksimum 510 < 512)
cfg.A0 = 32; cfg.N0 = 4; cfg.NLIM = 8;   % adaptasi k (nilai awal & ambang)
ADAPTIVE = -1;       % penanda k adaptif (k statis = 0,1,2,...)

root = fileparts(mfilename('fullpath'));
outDir = fullfile(root, 'hasil');
if ~exist(outDir, 'dir'), mkdir(outDir); end

%% 2. Dataset (citra grayscale 8-bit 128x128 buatan notebook Python)
names = {'halus', 'sedang', 'berderau'};
IM = struct();
for i = 1:numel(names)
    IM.(names{i}) = imread(fullfile(root, 'dataset', [names{i} '.png']));
end

%% 3. Uji kebenaran: contoh kode Rice (k=2): n = 0,3,4,9,16 -> 000 011 1000 11001 1111000
for n = [0 3 4 9 16]
    q = bitshift(n, -2); r = bitand(n, 3);
    fprintf('n=%2d -> %s%s\n', n, [repmat('1', 1, q) '0'], dec2bin(r, 2));
end
test = IM.sedang(1:32, 1:32);
for pr = {'none', 'left', 'MED'}
    for km = [ADAPTIVE 2]
        bits = encode(test, pr{1}, km, 0, cfg);
        assert(isequal(decode(bits, size(test), pr{1}, km, 0, cfg), double(test)));
    end
end
disp('Round-trip lossless: OK untuk semua prediktor dan mode k');

%% 4. Eksperimen A: prediktor dan nilai k (citra "sedang", lossless)
expA = {'A','none',4; 'B','none',ADAPTIVE; 'C','left',2; 'D','left',3; 'E','left',ADAPTIVE; ...
        'F','MED',1; 'G','MED',2; 'H','MED',3; 'I','MED',ADAPTIVE};
rows = {};
for i = 1:size(expA, 1)
    rows{end+1} = packRow('A', expA{i,1}, 'sedang', expA{i,2}, expA{i,3}, 0, ...
                          runOne(IM.sedang, expA{i,2}, expA{i,3}, 0, cfg)); %#ok<SAGROW>
end

%% 5. Eksperimen B: jenis citra (MED + k adaptif, lossless)
for i = 1:numel(names)
    rows{end+1} = packRow('B', names{i}, names{i}, 'MED', ADAPTIVE, 0, ...
                          runOne(IM.(names{i}), 'MED', ADAPTIVE, 0, cfg)); %#ok<SAGROW>
end

%% 6. Eksperimen C: near-lossless, variasi delta (MED + k adaptif, citra "sedang")
for d = [0 1 2 4 8]
    rows{end+1} = packRow('C', sprintf('delta=%d', d), 'sedang', 'MED', ADAPTIVE, d, ...
                          runOne(IM.sedang, 'MED', ADAPTIVE, d, cfg)); %#ok<SAGROW>
end
T = vertcat(rows{:});
disp(T);
writetable(T, fullfile(outDir, 'tabel_hasil_matlab.csv'));

%% 7. Eksperimen E: 20 percobaan (citra dari dataset_percobaan/, sama dengan notebook Python)
CFG_E = { 'none-adaptif','none',ADAPTIVE,0; 'left-k2','left',2,0; 'left-k3','left',3,0; ...
          'left-adaptif','left',ADAPTIVE,0; 'MED-k1','MED',1,0; 'MED-k2','MED',2,0; ...
          'MED-k3','MED',3,0; 'MED-k4','MED',4,0; 'MED-adaptif','MED',ADAPTIVE,0; ...
          'MED-adaptif-d1','MED',ADAPTIVE,1; 'MED-adaptif-d2','MED',ADAPTIVE,2; ...
          'MED-adaptif-d4','MED',ADAPTIVE,4; 'MED-adaptif-d8','MED',ADAPTIVE,8 };
NT = 20; NC = size(CFG_E, 1);
CRm = zeros(NT, numel(names), NC); PSm = nan(NT, numel(names), NC);
rowsE = {};
for t = 1:NT
    for ci = 1:numel(names)
        img = imread(fullfile(root, 'dataset_percobaan', sprintf('seed%02d_%s.png', t-1, names{ci})));
        for k = 1:NC
            r = runOne(img, CFG_E{k,2}, CFG_E{k,3}, CFG_E{k,4}, cfg);
            CRm(t,ci,k) = r.CR; PSm(t,ci,k) = r.PSNR;
            row = packRow('E', CFG_E{k,1}, names{ci}, CFG_E{k,2}, CFG_E{k,3}, CFG_E{k,4}, r);
            row.Percobaan = t;
            rowsE{end+1} = row; %#ok<SAGROW>
        end
    end
    fprintf('Percobaan %2d/%d selesai\n', t, NT);
end
TE = vertcat(rowsE{:});
assert(all(TE.Valid), 'Ada run yang tidak valid');
writetable(TE, fullfile(outDir, 'tabel_20_percobaan_matlab.csv'));
fprintf('Eksperimen E: %d run, semua valid\n', height(TE));

% ringkasan rata-rata +- std (n = 20)
S = table();
for ci = 1:numel(names)
    for k = 1:NC
        v = CRm(:,ci,k); p = PSm(:,ci,k);
        S = [S; table(string(names{ci}), string(CFG_E{k,1}), mean(v), std(v), min(v), max(v), ...
              mean(p(isfinite(p))), 'VariableNames', ...
              {'Citra','Konfigurasi','CR_mean','CR_std','CR_min','CR_max','PSNR_mean'})]; %#ok<AGROW>
    end
end
writetable(S, fullfile(outDir, 'tabel_20_percobaan_ringkasan_matlab.csv'));

%% 8. Verifikasi silang dengan hasil Python (ukuran terkompresi harus identik)
pyFile = fullfile(outDir, 'tabel_20_percobaan_mentah.csv');
if exist(pyFile, 'file')
    C = readcell(pyFile); hdr = C(1,:);
    cK = find(strcmp(hdr, 'Konfigurasi')); cC = find(strcmp(hdr, 'Citra'));
    cP = find(strcmp(hdr, 'Percobaan'));   cU = find(strcmp(hdr, 'Ukuran (B)'));
    M = containers.Map();
    for i = 2:size(C, 1)
        M(sprintf('%d|%s|%s', C{i,cP}, C{i,cC}, C{i,cK})) = C{i,cU};
    end
    bad = 0;
    for i = 1:height(TE)
        key = sprintf('%d|%s|%s', TE.Percobaan(i), TE.Citra{i}, TE.Konfigurasi{i});
        if ~isKey(M, key) || M(key) ~= TE.Ukuran_B(i), bad = bad + 1; end
    end
    fprintf('Verifikasi vs Python: %d dari %d run berbeda ukuran\n', bad, height(TE));
end

%% 9. Grafik
figure('Position', [80 80 1200 350]);
for ci = 1:numel(names)
    subplot(1, 3, ci);
    idx = 1:9;                                   % 9 konfigurasi lossless
    bar(squeeze(mean(CRm(:,ci,idx), 1))); hold on;
    errorbar(1:9, squeeze(mean(CRm(:,ci,idx), 1)), squeeze(std(CRm(:,ci,idx), 0, 1)), 'k.');
    set(gca, 'XTick', 1:9, 'XTickLabel', CFG_E(idx,1), 'XTickLabelRotation', 60);
    title(sprintf('CR rata-rata +- std (n=20): %s', names{ci})); ylabel('CR');
end
saveas(gcf, fullfile(outDir, 'gambar_matlab_CR_rata2_std.png'));

figure('Position', [80 80 520 380]); hold on;
for ci = 1:numel(names)
    dIdx = 10:13;                                % delta = 1,2,4,8
    plot(squeeze(mean(CRm(:,ci,dIdx), 1)), squeeze(mean(PSm(:,ci,dIdx), 1)), 'o-');
end
legend(names); xlabel('CR'); ylabel('PSNR (dB)'); title('Near-lossless: CR vs PSNR');
saveas(gcf, fullfile(outDir, 'gambar_matlab_tradeoff.png'));

%% ===================== FUNGSI LOKAL =====================

function r = runOne(img, pred, kmode, delta, cfg)
    tic; bits = encode(img, pred, kmode, delta, cfg); tEnc = toc;
    nbyte = ceil(numel(bits) / 8);               % ukuran file (dengan padding ke byte)
    tic; rec = decode(bits, size(img), pred, kmode, delta, cfg); tDec = toc;
    err = rec - double(img);
    if delta == 0, ok = all(err(:) == 0); else, ok = max(abs(err(:))) <= delta; end
    mse = mean(err(:).^2);
    if mse == 0, ps = Inf; else, ps = 10*log10(255^2 / mse); end
    r = struct('bytes', nbyte, 'CR', numel(img)/nbyte, 'bpp', 8*nbyte/numel(img), ...
               'tEnc', tEnc, 'tDec', tDec, 'PSNR', ps, 'valid', ok);
end

function row = packRow(exper, conf, citra, pred, kmode, delta, r)
    if kmode < 0, ks = 'adaptive'; else, ks = num2str(kmode); end
    row = table(string(exper), {conf}, {citra}, {pred}, {ks}, delta, r.bytes, ...
                round(r.CR,3), round(r.bpp,3), round(r.tEnc,3), round(r.tDec,3), r.PSNR, r.valid, ...
                'VariableNames', {'Eksperimen','Konfigurasi','Citra','Prediktor','k','delta', ...
                                  'Ukuran_B','CR','bpp','Waktu_enc_s','Waktu_dec_s','PSNR_dB','Valid'});
    row.Percobaan = 0;
end

function p = predictPix(rec, i, j, mode)
    % i,j berbasis 1; rec = citra rekonstruksi (double)
    if strcmp(mode, 'none'), p = 0; return; end
    if j > 1, a = rec(i, j-1); elseif i > 1, a = rec(i-1, j); else, a = 128; end   % kiri
    if strcmp(mode, 'left'), p = a; return; end
    if i > 1, b = rec(i-1, j); else, b = a; end                                    % atas
    if i > 1 && j > 1, c = rec(i-1, j-1); else, c = b; end                         % kiri-atas
    if c >= max(a, b), p = min(a, b);                                              % MED
    elseif c <= min(a, b), p = max(a, b);
    else, p = a + b - c; end
end

function k = adaptiveK(A, N)
    k = 0;
    while N * 2^k < A, k = k + 1; end            % k terkecil dengan N*2^k >= A
end

function bits = encode(img, pred, kmode, delta, cfg)
    [H, W] = size(img); img = double(img);
    rec = zeros(H, W); step = 2*delta + 1;
    A = cfg.A0; N = cfg.N0;
    bits = zeros(1, H*W*(cfg.QMAX + 1 + cfg.EB), 'uint8'); pos = 0;
    for i = 1:H
        for j = 1:W
            p = predictPix(rec, i, j, pred);
            e = img(i,j) - p;
            if e >= 0, eq = floor((e + delta)/step); else, eq = -floor((-e + delta)/step); end
            rec(i,j) = min(255, max(0, p + eq*step));
            if eq >= 0, n = 2*eq; else, n = -2*eq - 1; end                         % zigzag
            if kmode < 0, k = adaptiveK(A, N); else, k = kmode; end
            q = bitshift(n, -k);
            if q > cfg.QMAX                                                          % escape
                bits(pos+1 : pos+cfg.QMAX+1) = 1; pos = pos + cfg.QMAX + 1;
                bits(pos+1 : pos+cfg.EB) = bitget(n, cfg.EB:-1:1); pos = pos + cfg.EB;
            else
                bits(pos+1 : pos+q) = 1; pos = pos + q;                              % unary q
                pos = pos + 1;                                                       % bit 0 pemisah
                if k > 0
                    bits(pos+1 : pos+k) = bitget(bitand(n, 2^k - 1), k:-1:1); pos = pos + k;
                end
            end
            if kmode < 0
                A = A + n; N = N + 1;
                if N >= cfg.NLIM, A = floor(A/2); N = floor(N/2); end
            end
        end
    end
    bits = bits(1:pos);
end

function rec = decode(bits, sz, pred, kmode, delta, cfg)
    H = sz(1); W = sz(2);
    rec = zeros(H, W); step = 2*delta + 1;
    A = cfg.A0; N = cfg.N0; pos = 1;
    for i = 1:H
        for j = 1:W
            if kmode < 0, k = adaptiveK(A, N); else, k = kmode; end
            q = 0;
            while bits(pos) == 1 && q <= cfg.QMAX, q = q + 1; pos = pos + 1; end
            if q > cfg.QMAX                                                          % escape
                n = sum(double(bits(pos:pos+cfg.EB-1)) .* 2.^(cfg.EB-1:-1:0)); pos = pos + cfg.EB;
            else
                pos = pos + 1;                                                       % bit 0 pemisah
                if k > 0
                    r = sum(double(bits(pos:pos+k-1)) .* 2.^(k-1:-1:0)); pos = pos + k;
                else, r = 0; end
                n = q * 2^k + r;
            end
            if mod(n, 2) == 0, e = n/2; else, e = -(n + 1)/2; end                    % unzigzag
            p = predictPix(rec, i, j, pred);
            rec(i,j) = min(255, max(0, p + e*step));
            if kmode < 0
                A = A + n; N = N + 1;
                if N >= cfg.NLIM, A = floor(A/2); N = floor(N/2); end
            end
        end
    end
end
