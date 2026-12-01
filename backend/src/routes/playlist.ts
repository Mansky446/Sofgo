import { PlaylistRepo } from "../models/playlist.ts";
import { MAX_UPLOAD_BYTES, UploadStorage } from "../models/upload.ts";
import { UserRepo } from "../models/user.ts";
import {
    ndb,
    parseRequestBody,
    RESPONSE_400,
    RESPONSE_401,
    RESPONSE_404,
    RESPONSE_500,
    RESPONSE_INIT_200,
    router,
    validateAndGetToken
} from "./holder.ts";

router.getAuth("/playlists", async (req: Request): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const rows = await PlaylistRepo.listByUser(db, userId);
        const data = rows.map((row) => ({
            id: row.id,
            user_id: row.user_id,
            name: row.name,
            description: row.description,
            cover_url: row.cover_url,
            item_count: Number(row.item_count ?? 0),
            created_at: row.created_at
        }));
        return new Response(JSON.stringify({ data }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.post("/playlists", async (req: Request): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const body = await parseRequestBody(req);
    if (body == null) {
        return RESPONSE_400();
    }

    const rawName = body["name"];
    const rawDescription = body["description"];
    const rawCoverUrl = body["cover_url"];
    if (rawName == null || typeof rawName != "string") {
        return RESPONSE_400();
    }

    const name = rawName.trim();
    if (name.length == 0 || name.length > 100) {
        return RESPONSE_400();
    }

    let description: string | null = null;
    if (rawDescription != null) {
        if (typeof rawDescription != "string") {
            return RESPONSE_400();
        }
        const trimmed = rawDescription.trim();
        if (trimmed.length > 255) {
            return RESPONSE_400();
        }
        description = trimmed.length > 0 ? trimmed : null;
    }

    let coverUrl: string | null = null;
    if (rawCoverUrl != null) {
        if (typeof rawCoverUrl != "string") {
            return RESPONSE_400();
        }
        const trimmedCover = rawCoverUrl.trim();
        if (trimmedCover.length > 500) {
            return RESPONSE_400();
        }
        coverUrl = trimmedCover.length > 0 ? trimmedCover : null;
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const created = await PlaylistRepo.createPlaylist(db, userId, name, description, coverUrl);
        if (!created) {
            return RESPONSE_500();
        }
        return new Response(JSON.stringify({ data: created }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.post("/playlists/cover", async (req: Request): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const contentType = req.headers.get("Content-Type") ?? "";
    if (!contentType.includes("multipart/form-data")) {
        return RESPONSE_400();
    }

    let formData: FormData;
    try {
        formData = await req.formData();
    } catch (_e) {
        return RESPONSE_400();
    }

    const entry = formData.get("file") ?? formData.get("cover") ?? formData.get("image");
    if (!(entry instanceof File)) {
        return RESPONSE_400();
    }

    if (entry.size <= 0 || entry.size > MAX_UPLOAD_BYTES) {
        return RESPONSE_400();
    }

    const ext = UploadStorage.resolveExtension(entry.name, entry.type);
    if (!ext) {
        return RESPONSE_400();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const bytes = new Uint8Array(await entry.arrayBuffer());
        const relativePath = await UploadStorage.saveCoverImage(bytes, ext);
        const origin = new URL(req.url).origin;
        const coverUrl = `${origin}${relativePath}`;
        return new Response(
            JSON.stringify({ cover_url: coverUrl, path: relativePath }),
            RESPONSE_INIT_200
        );
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.get("/uploads/:filename", async (filename: string): Promise<Response> => {
    const resolved = UploadStorage.validateAndResolvePath(filename);
    if (!resolved) {
        return RESPONSE_404();
    }

    try {
        const file = await Deno.open(resolved.path, { read: true });
        return new Response(file.readable, {
            status: 200,
            statusText: "OK",
            headers: {
                "Content-Type": resolved.contentType,
                "Cache-Control": "public, max-age=31536000"
            }
        });
    } catch (_e) {
        return RESPONSE_404();
    }
});

router.post("/playlists/:id", async (req: Request, id: string): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const playlistId = parseInt(id);
    if (Number.isNaN(playlistId) || playlistId <= 0) {
        return RESPONSE_400();
    }

    const body = await parseRequestBody(req);
    if (body == null) {
        return RESPONSE_400();
    }

    const rawName = body["name"];
    const rawDescription = body["description"];
    const rawCoverUrl = body["cover_url"];
    if (rawName == null || typeof rawName != "string") {
        return RESPONSE_400();
    }

    const name = rawName.trim();
    if (name.length == 0 || name.length > 100) {
        return RESPONSE_400();
    }

    let description: string | null = null;
    if (rawDescription != null) {
        if (typeof rawDescription != "string") {
            return RESPONSE_400();
        }
        const trimmed = rawDescription.trim();
        if (trimmed.length > 255) {
            return RESPONSE_400();
        }
        description = trimmed.length > 0 ? trimmed : null;
    }

    let coverUrl: string | null = null;
    if (rawCoverUrl != null) {
        if (typeof rawCoverUrl != "string") {
            return RESPONSE_400();
        }
        const trimmedCover = rawCoverUrl.trim();
        if (trimmedCover.length > 500) {
            return RESPONSE_400();
        }
        coverUrl = trimmedCover.length > 0 ? trimmedCover : null;
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const owned = await PlaylistRepo.isOwnedByUser(db, playlistId, userId);
        if (!owned) {
            return RESPONSE_404();
        }
        const updated = await PlaylistRepo.updatePlaylist(
            db,
            playlistId,
            userId,
            name,
            description,
            coverUrl
        );
        if (!updated) {
            return RESPONSE_500();
        }
        return new Response(
            JSON.stringify({
                data: {
                    ...updated,
                    item_count: Number(updated.item_count ?? 0)
                }
            }),
            RESPONSE_INIT_200
        );
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.delete("/playlists/:id", async (req: Request, id: string): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const playlistId = parseInt(id);
    if (Number.isNaN(playlistId) || playlistId <= 0) {
        return RESPONSE_400();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const deleted = await PlaylistRepo.deletePlaylist(db, playlistId, userId);
        if (!deleted) {
            return RESPONSE_404();
        }
        return new Response(JSON.stringify({ message: "Success" }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.getAuth("/playlists/:id/items", async (req: Request, id: string): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const playlistId = parseInt(id);
    if (Number.isNaN(playlistId) || playlistId <= 0) {
        return RESPONSE_400();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const owned = await PlaylistRepo.isOwnedByUser(db, playlistId, userId);
        if (!owned) {
            return RESPONSE_404();
        }
        const rows = await PlaylistRepo.listItems(db, playlistId);
        return new Response(JSON.stringify({ data: rows }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.post("/playlists/:id/items", async (req: Request, id: string): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const playlistId = parseInt(id);
    if (Number.isNaN(playlistId) || playlistId <= 0) {
        return RESPONSE_400();
    }

    const body = await parseRequestBody(req);
    if (body == null) {
        return RESPONSE_400();
    }

    const rawSurahId = body["surah_id"];
    const surahId = typeof rawSurahId == "number"
        ? rawSurahId
        : typeof rawSurahId == "string"
        ? parseInt(rawSurahId)
        : NaN;
    if (Number.isNaN(surahId) || surahId < 0) {
        return RESPONSE_400();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const owned = await PlaylistRepo.isOwnedByUser(db, playlistId, userId);
        if (!owned) {
            return RESPONSE_404();
        }
        await PlaylistRepo.addItem(db, playlistId, surahId);
        return new Response(JSON.stringify({ message: "Success" }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.delete("/playlists/:id/items/:surahId", async (req: Request, id: string, surahId: string): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const playlistId = parseInt(id);
    const parsedSurahId = parseInt(surahId);
    if (Number.isNaN(playlistId) || playlistId <= 0 || Number.isNaN(parsedSurahId) || parsedSurahId < 0) {
        return RESPONSE_400();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        const owned = await PlaylistRepo.isOwnedByUser(db, playlistId, userId);
        if (!owned) {
            return RESPONSE_404();
        }
        await PlaylistRepo.removeItem(db, playlistId, parsedSurahId);
        return new Response(JSON.stringify({ message: "Success" }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});
