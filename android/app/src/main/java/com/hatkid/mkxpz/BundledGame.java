package com.hatkid.mkxpz;

import android.content.Context;
import android.content.res.AssetManager;

import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;

/** Installs the optional, offline BLACK SOULS bundle from APK assets. */
public final class BundledGame
{
    public static final String GAME_ID = BuildConfig.GAME_ID;
    public static final String GAME_TITLE = BuildConfig.GAME_TITLE;
    private static final String ASSET_ROOT = "bundle";

    public interface Listener
    {
        void onProgress(String current, long done, long total);
    }

    private BundledGame() {}

    public static boolean isPresent(Context ctx)
    {
        return !assetText(ctx, ASSET_ROOT + "/version").isEmpty();
    }

    public static File gameDir(Context ctx)
    {
        return new File(AppPaths.games(ctx), GAME_TITLE);
    }

    /**
     * Extracts a changed bundle to temporary folders and only then replaces the
     * previous installation. Saves and touch settings are outside these folders.
     */
    public static File ensureInstalled(Context ctx, Listener listener) throws IOException
    {
        String version = assetText(ctx, ASSET_ROOT + "/version");
        if (version.isEmpty())
            throw new IOException("BLACK SOULS assets are not included in this APK");

        File game = gameDir(ctx);
        File marker = new File(ctx.getFilesDir(), GAME_ID + "-bundle.version");
        if (version.equals(fileText(marker)) && new File(game, "Game.ini").isFile()
            && new File(game, "Data/Scripts.rvdata2").isFile())
            return game;

        long total;
        try {
            total = Long.parseLong(assetText(ctx, ASSET_ROOT + "/size"));
        } catch (Exception e) {
            throw new IOException("Invalid bundled asset size", e);
        }
        long required = total + 64L * 1024L * 1024L;
        if (AppPaths.root(ctx).getFreeSpace() < required)
            throw new IOException("Недостаточно места: после установки APK нужно ещё около "
                + (required / 1024 / 1024) + " МБ для распаковки игры");

        File games = AppPaths.games(ctx);
        File tmpGame = new File(games, "." + GAME_TITLE + ".extracting");
        File rtpParent = AppPaths.ensure(new File(AppPaths.root(ctx), "RTP"));
        File rtp = new File(rtpParent, "RPGVXAce");
        File tmpRtp = new File(rtpParent, ".RPGVXAce.extracting");
        deleteRecursive(tmpGame);
        deleteRecursive(tmpRtp);

        AssetManager assets = ctx.getAssets();
        long[] done = {0};
        long[] lastUpdate = {0};
        try {
            copyTree(assets, ASSET_ROOT + "/game", tmpGame, total, done, lastUpdate, listener);
            copyTree(assets, ASSET_ROOT + "/rtp", tmpRtp, total, done, lastUpdate, listener);

            deleteRecursive(rtp);
            if (!tmpRtp.renameTo(rtp))
                throw new IOException("Не удалось установить RTP в " + rtp);
            deleteRecursive(game);
            if (!tmpGame.renameTo(game))
                throw new IOException("Не удалось установить игру в " + game);
            writeText(marker, version);
            if (listener != null)
                listener.onProgress("Готово", total, total);
            return game;
        } catch (IOException e) {
            deleteRecursive(tmpGame);
            deleteRecursive(tmpRtp);
            throw e;
        }
    }

    private static void copyTree(AssetManager assets, String source, File target,
        long total, long[] done, long[] lastUpdate, Listener listener) throws IOException
    {
        String[] children = assets.list(source);
        if (children != null && children.length > 0) {
            if (!target.isDirectory() && !target.mkdirs())
                throw new IOException("Не удалось создать " + target);
            for (String child : children)
                copyTree(assets, source + "/" + child, new File(target, child),
                    total, done, lastUpdate, listener);
            return;
        }

        File parent = target.getParentFile();
        if (parent != null && !parent.isDirectory() && !parent.mkdirs())
            throw new IOException("Не удалось создать " + parent);
        try (InputStream in = assets.open(source, AssetManager.ACCESS_STREAMING);
             OutputStream out = new FileOutputStream(target)) {
            byte[] buffer = new byte[256 * 1024];
            int read;
            while ((read = in.read(buffer)) >= 0) {
                if (read == 0)
                    continue;
                out.write(buffer, 0, read);
                done[0] += read;
                long now = System.currentTimeMillis();
                if (listener != null && now - lastUpdate[0] >= 200) {
                    lastUpdate[0] = now;
                    listener.onProgress(target.getName(), done[0], total);
                }
            }
        }
    }

    private static String assetText(Context ctx, String name)
    {
        try (InputStream in = ctx.getAssets().open(name)) {
            return new String(readAll(in), "UTF-8").trim();
        } catch (Exception e) {
            return "";
        }
    }

    private static String fileText(File file)
    {
        if (!file.isFile())
            return "";
        try (InputStream in = new FileInputStream(file)) {
            return new String(readAll(in), "UTF-8").trim();
        } catch (Exception e) {
            return "";
        }
    }

    private static byte[] readAll(InputStream in) throws IOException
    {
        java.io.ByteArrayOutputStream out = new java.io.ByteArrayOutputStream();
        byte[] buffer = new byte[4096];
        int read;
        while ((read = in.read(buffer)) >= 0)
            out.write(buffer, 0, read);
        return out.toByteArray();
    }

    private static void writeText(File file, String text) throws IOException
    {
        try (OutputStream out = new FileOutputStream(file)) {
            out.write((text + "\n").getBytes("UTF-8"));
        }
    }

    private static void deleteRecursive(File file)
    {
        if (file == null || !file.exists())
            return;
        File[] children = file.listFiles();
        if (children != null)
            for (File child : children)
                deleteRecursive(child);
        //noinspection ResultOfMethodCallIgnored
        file.delete();
    }
}
