import { SavedAyatRepo } from "../models/saved_ayat.ts";
import { UserRepo } from "../models/user.ts";
import {
    ndb,
    parseRequestBody,
    RESPONSE_400,
    RESPONSE_401,
    RESPONSE_500,
    RESPONSE_INIT_200,
    router,
    validateAndGetToken
} from "./holder.ts";

router.getAuth("/saved-ayats", async (req: Request): Promise<Response> => {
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
        const rows = await SavedAyatRepo.listByUser(db, userId);
        return new Response(JSON.stringify({ data: rows }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.post("/saved-ayats", async (req: Request): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const body = await parseRequestBody(req);
    if (body == null) {
        return RESPONSE_400();
    }

    const rawSurahId = body["surah_id"];
    const rawAyatNumber = body["ayat_number"];

    const surahId = typeof rawSurahId == "number"
        ? rawSurahId
        : typeof rawSurahId == "string"
        ? parseInt(rawSurahId)
        : NaN;
    const ayatNumber = typeof rawAyatNumber == "number"
        ? rawAyatNumber
        : typeof rawAyatNumber == "string"
        ? parseInt(rawAyatNumber)
        : NaN;

    if (Number.isNaN(surahId) || surahId < 0 || Number.isNaN(ayatNumber) || ayatNumber <= 0) {
        return RESPONSE_400();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        await SavedAyatRepo.save(db, userId, surahId, ayatNumber);
        return new Response(JSON.stringify({ message: "Success" }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});

router.delete("/saved-ayats/:surahId/:ayatNumber", async (req: Request, surahId: string, ayatNumber: string): Promise<Response> => {
    const token = validateAndGetToken(req);
    if (!token) {
        return RESPONSE_401();
    }

    const parsedSurahId = parseInt(surahId);
    const parsedAyatNumber = parseInt(ayatNumber);
    if (Number.isNaN(parsedSurahId) || parsedSurahId < 0 || Number.isNaN(parsedAyatNumber) || parsedAyatNumber <= 0) {
        return RESPONSE_400();
    }

    let db;
    try {
        db = await ndb.clientPool.acquire();
        const userId = await UserRepo.authByToken(db, token);
        if (userId == null) {
            return RESPONSE_401();
        }
        await SavedAyatRepo.remove(db, userId, parsedSurahId, parsedAyatNumber);
        return new Response(JSON.stringify({ message: "Success" }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    } finally {
        if (db) {
            await db.release();
        }
    }
});
