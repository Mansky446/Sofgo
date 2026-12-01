import { MAX_SURAH, SurahRepo } from "../models/surah.ts";
import { AyatRepo, MAX_AYAT } from "../models/ayat.ts";
import { getCachePath } from "../models/cache.ts";
import { UserRepo } from "../models/user.ts";
import { PlaylistRepo } from "../models/playlist.ts";
import { MAX_UPLOAD_BYTES, UploadStorage } from "../models/upload.ts";
import { SavedAyatRepo } from "../models/saved_ayat.ts";
import { IbadahCache } from "../models/ibadah_cache.ts";

import {
  createServer,
  type NDB,
  type Nserver,
  openDB,
  openHTTP,
  shutdown,
} from "../server.ts";

function compileRoute(
  server: Nserver,
  ndb: NDB,
): (req: Request) => Promise<Response> {
  const RESPONSE_INIT_200: ResponseInit = {
    status: 200,
    statusText: "OK",
    headers: { "Content-Type": "application/json; charset=utf-8" },
  };
  const RESPONSE_INIT_400: ResponseInit = {
    status: 400,
    statusText: "Bad Request",
    headers: { "Content-Type": "application/json; charset=utf-8" },
  };

  const RESPONSE_400 = () =>
    new Response(
      '{"message":"Invalid request format"}',
      RESPONSE_INIT_400,
    );
  const RESPONSE_401 = () =>
    new Response(
      '{"message":"Authentication failed"}',
      {
        status: 401,
        statusText: "Unauthorized",
        headers: {
          "Content-Type": "application/json; charset=utf-8",
        },
      },
    );
  const RESPONSE_403 = () =>
    new Response(
      '{"message":"Got forbidden access to spesified url"}',
      {
        status: 401,
        statusText: "Forbidden",
        headers: {
          "Content-Type": "application/json; charset=utf-8",
        },
      },
    );
  const RESPONSE_404 = () =>
    new Response(
      '{"message":"Unknown url"}',
      {
        status: 404,
        statusText: "Not Found",
        headers: {
          "Content-Type": "application/json; charset=utf-8",
        },
      },
    );
  const RESPONSE_405 = () =>
    new Response(
      '{"message":"Method mismatch"}',
      {
        status: 405,
        statusText: "Method Not Allowed",
        headers: {
          "Content-Type": "application/json; charset=utf-8",
        },
      },
    );
  const RESPONSE_429 = () =>
    new Response(
      '{"message":"Too many requests from your device"}',
      {
        status: 405,
        statusText: "Too Many Requests",
        headers: {
          "Content-Type": "application/json; charset=utf-8",
        },
      },
    );
  const RESPONSE_500 = () =>
    new Response(
      '{"message":"Failed to process request due server error"}',
      {
        status: 500,
        statusText: "Internal Server Error",
        headers: {
          "Content-Type": "application/json; charset=utf-8",
        },
      },
    );
  const RESPONSE_503 = () =>
    new Response(
      '{"message":"Server busy and unavailable right now"}',
      {
        status: 503,
        statusText: "Service Unavailable",
        headers: {
          "Content-Type": "application/json; charset=utf-8",
        },
      },
    );
  async function validateAndGetFormData(
    req: Request,
  ): Promise<FormData | null> {
    const contentType = req.headers.get("Content-Type");
    if (
      contentType == null ||
      !contentType.includes("application/x-www-form-urlencoded")
    ) {
      return null;
    }
    try {
      const formData = await req.formData();
      return formData;
    } catch (_e) {
      return null;
    }
  }
  async function parseRequestBody(
    req: Request,
  ): Promise<Record<string, unknown> | null> {
    const contentType = req.headers.get("Content-Type") ?? "";
    if (contentType.includes("application/json")) {
      try {
        const data = await req.json();
        if (data != null && typeof data == "object" && !Array.isArray(data)) {
          return data as Record<string, unknown>;
        }
        return null;
      } catch (_e) {
        return null;
      }
    }
    if (contentType.includes("application/x-www-form-urlencoded")) {
      try {
        const formData = await req.formData();
        const obj: Record<string, unknown> = {};
        for (const [k, v] of formData.entries()) {
          obj[k] = v;
        }
        return obj;
      } catch (_e) {
        return null;
      }
    }
    return null;
  }
  function validateAndGetToken(req: Request) {
    const authorization = req.headers.get("Authorization");
    if (
      authorization == null || authorization.length != (7 + 36) ||
      !authorization.startsWith("Bearer ")
    ) {
      return null;
    }
    return authorization.substring(7);
  }

  return async (__r: Request): Promise<Response> => {
    const __m = __r.method;
    const __ou = new URL(__r.url);
    const __u =
      __ou.pathname.length > 1 && __ou.pathname[__ou.pathname.length - 1] == "/"
        ? __ou.pathname.substring(0, __ou.pathname.length - 1)
        : __ou.pathname;
    switch (__u) {
      case "/init-surah":
        switch (__m) {
          case "GET": {
            let search = __ou.searchParams;
            let req = __r;
            const surahs = SurahRepo.gets();
            const data = new Array(20);
            for (let i = 0; i < 20; i++) {
              const surah = surahs[i];
              data[i] = {
                id: i,
                no: i + 1,
                name: surah.name,
                arabName: surah.arabName,
                ayatCount: surah.ayatCount,
                from: surah.from,
                meaning: surah.meaning,
              };
            }
            return new Response(
              JSON.stringify({
                surahCount: MAX_SURAH,
                fetchedCount: 20,
                data,
              }),
              RESPONSE_INIT_200,
            );
          }
          default:
            return RESPONSE_405();
        }
      case "/surah":
        switch (__m) {
          case "GET": {
            let search = __ou.searchParams;
            let req = __r;
            const rawFrom = search.get("from");
            const rawLimit = search.get("limit");
            let from = 0;
            if (rawFrom != null) {
              const cfrom = parseInt(rawFrom);
              from = Number.isNaN(cfrom) ? from : cfrom;
              if (from >= MAX_SURAH) {
                return new Response(
                  JSON.stringify({
                    fetchedCount: 0,
                    data: [],
                  }),
                  RESPONSE_INIT_200,
                );
              }
            }
            let limit = 30;
            if (rawLimit != null) {
              const climit = parseInt(rawLimit);
              limit = Number.isNaN(climit) || limit < climit ? limit : climit;
              if (limit <= 0) {
                return new Response(
                  JSON.stringify({
                    fetchedCount: 0,
                    data: [],
                  }),
                  RESPONSE_INIT_200,
                );
              }
            }
            const fetchedCount = Math.min(MAX_SURAH - from, limit);
            const surahs = SurahRepo.gets();
            const data = new Array(fetchedCount);
            for (let i = 0, j = from; i < fetchedCount; i++, j++) {
              const surah = surahs[j];
              data[i] = {
                id: j,
                no: j + 1,
                name: surah.name,
                arabName: surah.arabName,
                ayatCount: surah.ayatCount,
                from: surah.from,
                meaning: surah.meaning,
              };
            }
            return new Response(
              JSON.stringify({
                fetchedCount,
                data,
              }),
              RESPONSE_INIT_200,
            );
          }
          default:
            return RESPONSE_405();
        }
      case "/user/register":
        switch (__m) {
          case "POST": {
            let req = __r;
            const formData = await validateAndGetFormData(req);
            if (formData == null) {
              return RESPONSE_400();
            }
            const rawName = formData.get("name");
            const rawEmail = formData.get("email");
            const rawPassword = formData.get("password");
            if (
              rawEmail == null || typeof rawEmail != "string" ||
              rawPassword == null || typeof rawPassword != "string"
            ) {
              return RESPONSE_400();
            }
            let name = null;
            const email = rawEmail.trim();
            const password = rawPassword.trim();
            if (
              email.length == 0 ||
              email.match(/^[a-zA-Z0-9\-\._]+@[a-zA-Z0-9\-]+\.[a-zA-Z\.]+$/) ==
                null ||
              email.length > 100 || password.length < 8 || password.length > 100
            ) {
              return RESPONSE_400();
            }
            if (rawName != null) {
              if (typeof rawName != "string") {
                return RESPONSE_400();
              }
              name = rawName.trim();
              if (name.length == 0) {
                name = null;
              } else if (name.length > 100) {
                return RESPONSE_400();
              }
            }
            let db;
            try {
              db = await ndb.clientPool.acquire();
              const success = await UserRepo.insert(db, name, email, password);
              if (!success) {
                return new Response("Email has been used", RESPONSE_INIT_400);
              }
            } catch (e) {
              if (e instanceof Error) {
                console.error(`Error: ${e.message}`);
              }
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
            return new Response(
              JSON.stringify({
                message: "Success",
              }),
              RESPONSE_INIT_200,
            );
          }
          default:
            return RESPONSE_405();
        }
      case "/user/login":
        switch (__m) {
          case "POST": {
            let req = __r;
            const formData = await validateAndGetFormData(req);
            if (formData == null) {
              return RESPONSE_400();
            }
            const rawEmail = formData.get("email");
            const rawPassword = formData.get("password");
            if (
              rawEmail == null || typeof rawEmail != "string" ||
              rawPassword == null || typeof rawPassword != "string"
            ) {
              return RESPONSE_400();
            }
            const email = rawEmail.trim();
            const password = rawPassword.trim();
            if (
              email.length == 0 ||
              email.match(/^[a-zA-Z0-9\-\._]+@[a-zA-Z0-9\-]+\.[a-zA-Z\.]+$/) ==
                null ||
              email.length > 100 || password.length < 8 || password.length > 100
            ) {
              return RESPONSE_400();
            }
            let db;
            let res;
            try {
              db = await ndb.clientPool.acquire();
              res = await UserRepo.authNew(db, email, password);
              if (!res) {
                return new Response(
                  "Credential doesn't match",
                  RESPONSE_INIT_400,
                );
              }
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
            return new Response(JSON.stringify(res), RESPONSE_INIT_200);
          }
          default:
            return RESPONSE_405();
        }
      case "/user/get":
        switch (__m) {
          case "POST": {
            let req = __r;
            const formData = await validateAndGetFormData(req);
            if (formData == null) {
              return RESPONSE_400();
            }
            const rawId = formData.get("id");
            if (rawId == null || typeof rawId != "string") {
              return RESPONSE_400();
            }
            const id = parseInt(rawId);
            if (Number.isNaN(id) || id < 0) {
              return RESPONSE_400();
            }
            const token = validateAndGetToken(req);
            if (!token) {
              return RESPONSE_401();
            }
            let db;
            let res;
            try {
              db = await ndb.clientPool.acquire();
              res = await UserRepo.authAndGet(db, token, id);
              if (!res) {
                return RESPONSE_401();
              }
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
            return new Response(
              JSON.stringify({
                id: id,
                name: res.name,
                email: res.email,
              }),
              RESPONSE_INIT_200,
            );
          }
          default:
            return RESPONSE_405();
        }
      case "/user/logout":
        switch (__m) {
          case "POST": {
            let req = __r;
            const formData = await validateAndGetFormData(req);
            if (formData == null) {
              return RESPONSE_400();
            }
            const rawId = formData.get("id");
            if (rawId == null || typeof rawId != "string") {
              return RESPONSE_400();
            }
            const id = parseInt(rawId);
            if (Number.isNaN(id) || id < 0) {
              return RESPONSE_400();
            }
            const token = validateAndGetToken(req);
            if (!token) {
              return RESPONSE_401();
            }
            let db;
            let res;
            try {
              db = await ndb.clientPool.acquire();
              res = await UserRepo.authQuit(db, token, id);
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
            if (!res) {
              return RESPONSE_401();
            }
            return new Response(
              JSON.stringify({
                message: "Success",
              }),
              RESPONSE_INIT_200,
            );
          }
          default:
            return RESPONSE_405();
        }
      case "/user/delete":
        switch (__m) {
          case "POST": {
            let req = __r;
            const formData = await validateAndGetFormData(req);
            if (formData == null) {
              return RESPONSE_400();
            }
            const rawId = formData.get("id");
            if (rawId == null || typeof rawId != "string") {
              return RESPONSE_400();
            }
            const id = parseInt(rawId);
            if (Number.isNaN(id) || id < 0) {
              return RESPONSE_400();
            }
            const token = validateAndGetToken(req);
            if (!token) {
              return RESPONSE_401();
            }
            let db;
            try {
              db = await ndb.clientPool.acquire();
              const success = await UserRepo.auth(db, token, id);
              if (!success) {
                return RESPONSE_401();
              }
              await UserRepo.delete(db, id);
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
            return new Response(
              JSON.stringify({
                message: "Success",
              }),
              RESPONSE_INIT_200,
            );
          }
          default:
            return RESPONSE_405();
        }
      case "/user/edit":
        switch (__m) {
          case "POST": {
            let req = __r;
            const formData = await validateAndGetFormData(req);
            if (formData == null) {
              return RESPONSE_400();
            }
            const token = validateAndGetToken(req);
            if (!token) {
              return RESPONSE_401();
            }
            const rawId = formData.get("id");
            const rawName = formData.get("name");
            const rawEmail = formData.get("email");
            const rawPassword = formData.get("password");
            if (
              rawId == null || typeof rawId != "string" || rawEmail == null ||
              typeof rawEmail != "string"
            ) {
              return RESPONSE_400();
            }
            let name = null;
            let password = null;
            const email = rawEmail.trim();
            const id = parseInt(rawId);
            if (
              Number.isNaN(id) || id < 0 || email.length == 0 ||
              email.match(/^[a-zA-Z0-9\-\._]+@[a-zA-Z0-9\-]+\.[a-zA-Z\.]+$/) ==
                null ||
              email.length > 100
            ) {
              return RESPONSE_400();
            }
            if (rawName != null) {
              if (typeof rawName != "string") {
                return RESPONSE_400();
              }
              name = rawName.trim();
              if (name.length == 0) {
                name = null;
              } else if (name.length > 100) {
                return RESPONSE_400();
              }
            }
            if (rawPassword != null) {
              if (typeof rawPassword != "string") {
                return RESPONSE_400();
              }
              password = rawPassword.trim();
              if (password.length == 0) {
                password = null;
              } else if (password.length < 8 || password.length > 100) {
                return RESPONSE_400();
              }
            }
            let db;
            try {
              db = await ndb.clientPool.acquire();
              if (!await UserRepo.auth(db, token, id)) {
                return RESPONSE_401();
              }
              const success = await UserRepo.update(
                db,
                id,
                name,
                email,
                password,
              );
              if (!success) {
                return new Response("Email has been used", RESPONSE_INIT_400);
              }
            } catch (e) {
              if (e instanceof Error) {
                console.error(`Error: ${e.message}`);
              }
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
            return new Response(
              JSON.stringify({
                message: "Success",
              }),
              RESPONSE_INIT_200,
            );
          }
          default:
            return RESPONSE_405();
        }
      case "/playlists":
        switch (__m) {
          case "GET": {
            let search = __ou.searchParams;
            let req = __r;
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
                created_at: row.created_at,
              }));
              return new Response(
                JSON.stringify({
                  data,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
          }
          case "POST": {
            let req = __r;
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
            let description = null;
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
            let coverUrl = null;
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
              const created = await PlaylistRepo.createPlaylist(
                db,
                userId,
                name,
                description,
                coverUrl,
              );
              if (!created) {
                return RESPONSE_500();
              }
              return new Response(
                JSON.stringify({
                  data: created,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
          }
          default:
            return RESPONSE_405();
        }
      case "/playlists/cover":
        switch (__m) {
          case "POST": {
            let req = __r;
            const token = validateAndGetToken(req);
            if (!token) {
              return RESPONSE_401();
            }
            const contentType = req.headers.get("Content-Type") ?? "";
            if (!contentType.includes("multipart/form-data")) {
              return RESPONSE_400();
            }
            let formData;
            try {
              formData = await req.formData();
            } catch (_e) {
              return RESPONSE_400();
            }
            const entry = formData.get("file") ?? formData.get("cover") ??
              formData.get("image");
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
              const relativePath = await UploadStorage.saveCoverImage(
                bytes,
                ext,
              );
              const origin = new URL(req.url).origin;
              const coverUrl = `${origin}${relativePath}`;
              return new Response(
                JSON.stringify({
                  cover_url: coverUrl,
                  path: relativePath,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
          }
          default:
            return RESPONSE_405();
        }
      case "/saved-ayats":
        switch (__m) {
          case "GET": {
            let search = __ou.searchParams;
            let req = __r;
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
              return new Response(
                JSON.stringify({
                  data: rows,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
          }
          case "POST": {
            let req = __r;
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
            if (
              Number.isNaN(surahId) || surahId < 0 ||
              Number.isNaN(ayatNumber) || ayatNumber <= 0
            ) {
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
              return new Response(
                JSON.stringify({
                  message: "Success",
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            } finally {
              if (db) {
                await db.release();
              }
            }
          }
          default:
            return RESPONSE_405();
        }
      case "/ibadah/shalat/provinsi":
        switch (__m) {
          case "GET": {
            let search = __ou.searchParams;
            let req = __r;
            try {
              const data = await IbadahCache.getProvinsi();
              return new Response(
                JSON.stringify({
                  data,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            }
          }
          default:
            return RESPONSE_405();
        }
      case "/ibadah/shalat/kabkota":
        switch (__m) {
          case "POST": {
            let req = __r;
            const body = await parseRequestBody(req);
            if (body == null) {
              return RESPONSE_400();
            }
            const rawProvinsi = body["provinsi"];
            if (
              rawProvinsi == null || typeof rawProvinsi != "string" ||
              rawProvinsi.trim().length == 0
            ) {
              return RESPONSE_400();
            }
            try {
              const data = await IbadahCache.getKabKota(rawProvinsi.trim());
              return new Response(
                JSON.stringify({
                  data,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            }
          }
          default:
            return RESPONSE_405();
        }
      case "/ibadah/shalat/jadwal":
        switch (__m) {
          case "POST": {
            let req = __r;
            const body = await parseRequestBody(req);
            if (body == null) {
              return RESPONSE_400();
            }
            const rawProvinsi = body["provinsi"];
            const rawKabKota = body["kabkota"];
            if (
              rawProvinsi == null || typeof rawProvinsi != "string" ||
              rawProvinsi.trim().length == 0 || rawKabKota == null ||
              typeof rawKabKota != "string" || rawKabKota.trim().length == 0
            ) {
              return RESPONSE_400();
            }
            const now = new Date();
            const rawBulan = body["bulan"];
            const rawTahun = body["tahun"];
            const bulan = typeof rawBulan == "number"
              ? rawBulan
              : typeof rawBulan == "string"
              ? parseInt(rawBulan)
              : now.getMonth() + 1;
            const tahun = typeof rawTahun == "number"
              ? rawTahun
              : typeof rawTahun == "string"
              ? parseInt(rawTahun)
              : now.getFullYear();
            if (
              Number.isNaN(bulan) || bulan < 1 || bulan > 12 ||
              Number.isNaN(tahun) || tahun < 2000
            ) {
              return RESPONSE_400();
            }
            try {
              const data = await IbadahCache.getJadwalShalat(
                rawProvinsi.trim(),
                rawKabKota.trim(),
                bulan,
                tahun,
              );
              return new Response(
                JSON.stringify({
                  data,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            }
          }
          default:
            return RESPONSE_405();
        }
      case "/ibadah/doa":
        switch (__m) {
          case "GET": {
            let search = __ou.searchParams;
            let req = __r;
            try {
              const data = await IbadahCache.getDoaList();
              return new Response(
                JSON.stringify({
                  total: data.length,
                  data,
                }),
                RESPONSE_INIT_200,
              );
            } catch (_e) {
              return RESPONSE_500();
            }
          }
          default:
            return RESPONSE_405();
        }
      default:
        break;
    }
    let __i = 0;
    if (__u.startsWith("/surah/")) {
      __i = 7;
      {
        let __lsi = __u.indexOf("/", __i);
        __lsi = __lsi == -1 ? __u.length : __lsi;
        const __p1 = __u.substring(__i, __lsi);
        __i = __lsi;
        if (__lsi == __u.length) {
          switch (__m) {
            case "GET": {
              let id = __p1;
              let search = __ou.searchParams;
              let req = __r;
              const cid = parseInt(id);
              if (Number.isNaN(cid) || cid < 0 || cid >= MAX_SURAH) {
                return RESPONSE_404();
              }
              const surah = SurahRepo.get(cid);
              return new Response(
                JSON.stringify({
                  no: cid + 1,
                  name: surah.name,
                  arabName: surah.arabName,
                  ayatCount: surah.ayatCount,
                  from: surah.from,
                  meaning: surah.meaning,
                }),
                RESPONSE_INIT_200,
              );
            }
            default:
              return RESPONSE_405();
          }
        } else if (__u.startsWith("/init-ayat", __i)) {
          __i += 10;
          if (__u.length == __i) {
            switch (__m) {
              case "GET": {
                let surahId = __p1;
                let search = __ou.searchParams;
                let req = __r;
                const csurahId = parseInt(surahId);
                if (
                  Number.isNaN(csurahId) || csurahId < 0 ||
                  csurahId >= MAX_SURAH
                ) {
                  return RESPONSE_404();
                }
                const surah = SurahRepo.get(csurahId);
                const ayats = AyatRepo.gets();
                const fetchedCount = Math.min(10, surah.ayatCount);
                const data = new Array(fetchedCount);
                for (
                  let i = 0, j = surah.ayatStart;
                  i < fetchedCount;
                  i++, j++
                ) {
                  const ayat = ayats[j];
                  data[i] = {
                    id: j,
                    no: i + 1,
                    text: ayat.text,
                    arabText: ayat.arabText,
                    indoText: ayat.indoText,
                    isFavorite: false,
                    bookmarks: [],
                  };
                }
                return new Response(
                  JSON.stringify({
                    ayatCount: surah.ayatCount,
                    fetchedCount,
                    data,
                  }),
                  RESPONSE_INIT_200,
                );
              }
              default:
                return RESPONSE_405();
            }
          }
          return RESPONSE_404();
        } else if (__u.startsWith("/ayat", __i)) {
          __i += 5;
          if (__u.length == __i) {
            switch (__m) {
              case "GET": {
                let surahId = __p1;
                let search = __ou.searchParams;
                let req = __r;
                const csurahId = parseInt(surahId);
                if (
                  Number.isNaN(csurahId) || csurahId < 0 ||
                  csurahId >= MAX_SURAH
                ) {
                  return RESPONSE_404();
                }
                const rawFrom = search.get("from");
                const rawLimit = search.get("limit");
                const surah = SurahRepo.get(csurahId);
                let from = 0;
                if (rawFrom != null) {
                  const cfrom = parseInt(rawFrom);
                  from = Number.isNaN(cfrom) ? from : cfrom;
                  if (from >= surah.ayatCount) {
                    return new Response(
                      JSON.stringify({
                        fetchedCount: 0,
                        data: [],
                      }),
                      RESPONSE_INIT_200,
                    );
                  }
                }
                let limit = 15;
                if (rawLimit != null) {
                  const climit = parseInt(rawLimit);
                  limit = Number.isNaN(climit) || limit < climit
                    ? limit
                    : climit;
                  if (limit <= 0) {
                    return new Response(
                      JSON.stringify({
                        fetchedCount: 0,
                        data: [],
                      }),
                      RESPONSE_INIT_200,
                    );
                  }
                }
                const ayats = AyatRepo.gets();
                const fetchedCount = Math.min(limit, surah.ayatCount - from);
                const data = new Array(fetchedCount);
                for (
                  let i = 0, j = surah.ayatStart + from;
                  i < fetchedCount;
                  i++, j++
                ) {
                  const ayat = ayats[j];
                  data[i] = {
                    id: j,
                    no: i + from + 1,
                    text: ayat.text,
                    arabText: ayat.arabText,
                    indoText: ayat.indoText,
                    isFavorite: false,
                    bookmarks: [],
                  };
                }
                return new Response(
                  JSON.stringify({
                    fetchedCount,
                    data,
                  }),
                  RESPONSE_INIT_200,
                );
              }
              default:
                return RESPONSE_405();
            }
          }
          return RESPONSE_404();
        } else return RESPONSE_404();
      }
      return RESPONSE_404();
    } else if (__u.startsWith("/stream-ayat/")) {
      __i = 13;
      {
        let __lsi = __u.indexOf("/", __i);
        __lsi = __lsi == -1 ? __u.length : __lsi;
        const __p1 = __u.substring(__i, __lsi);
        __i = __lsi;
        if (__lsi == __u.length) {
          switch (__m) {
            case "GET": {
              let id = __p1;
              let search = __ou.searchParams;
              let req = __r;
              const cid = parseInt(id);
              if (Number.isNaN(cid) || cid < 0 || cid >= MAX_AYAT) {
                return RESPONSE_404();
              }
              const ayat = AyatRepo.get(cid);
              const cache = ayat.cache;
              let path;
              if (cache == null) {
                const promise = new Promise((resolve, reject) => {
                  const path = getCachePath(`${id}.mp3`);
                  // deno-lint-ignore no-explicit-any
                  (async (resolve, reject, path, rawPath, id) => {
                    try {
                      const info = await Deno.stat(path);
                      if (info.isFile) {
                        AyatRepo.updateCache(id, path);
                        resolve(path);
                        return;
                      }
                    } catch (e) {
                      if (!(e instanceof Deno.errors.NotFound)) {
                        reject(e);
                        return;
                      }
                    }
                    try {
                      using file = await Deno.open(path, {
                        write: true,
                        create: true,
                      });
                      const res = await fetch(rawPath);
                      if (!res.ok || !res.body) {
                        reject(
                          new Error(`Failed to fetch '${rawPath}' from API`),
                        );
                        return;
                      }
                      await res.body.pipeTo(file.writable, {
                        preventClose: true,
                      });
                    } catch (e) {
                      reject(e);
                      return;
                    }
                    AyatRepo.updateCache(id, path);
                    resolve(path);
                  })(resolve, reject, path, ayat.audio, cid);
                });
                AyatRepo.updateCache(cid, promise);
                try {
                  path = await promise;
                } catch (e) {
                  if (e instanceof Error) {
                    console.error(`Error: ${e.message}`);
                  }
                  return RESPONSE_500();
                }
              } else if (typeof cache == "string") {
                path = cache;
              } else {
                try {
                  path = await cache;
                } catch (e) {
                  if (e instanceof Error) {
                    console.error(`Error: ${e.message}`);
                  }
                  return RESPONSE_500();
                }
              }
              try {
                const file = await Deno.open(path, {
                  read: true,
                });
                return new Response(file.readable, {
                  status: 200,
                  statusText: "OK",
                  headers: {
                    "Content-Type": "audio/mpeg",
                  },
                });
              } catch (_e) {
                return RESPONSE_500();
              }
            }
            default:
              return RESPONSE_405();
          }
        } else return RESPONSE_404();
      }
      return RESPONSE_404();
    } else if (__u.startsWith("/uploads/")) {
      __i = 9;
      {
        let __lsi = __u.indexOf("/", __i);
        __lsi = __lsi == -1 ? __u.length : __lsi;
        const __p1 = __u.substring(__i, __lsi);
        __i = __lsi;
        if (__lsi == __u.length) {
          switch (__m) {
            case "GET": {
              let filename = __p1;
              let search = __ou.searchParams;
              let req = __r;
              const resolved = UploadStorage.validateAndResolvePath(filename);
              if (!resolved) {
                return RESPONSE_404();
              }
              try {
                const file = await Deno.open(resolved.path, {
                  read: true,
                });
                return new Response(file.readable, {
                  status: 200,
                  statusText: "OK",
                  headers: {
                    "Content-Type": resolved.contentType,
                    "Cache-Control": "public, max-age=31536000",
                  },
                });
              } catch (_e) {
                return RESPONSE_404();
              }
            }
            default:
              return RESPONSE_405();
          }
        } else return RESPONSE_404();
      }
      return RESPONSE_404();
    } else if (__u.startsWith("/playlists/")) {
      __i = 11;
      {
        let __lsi = __u.indexOf("/", __i);
        __lsi = __lsi == -1 ? __u.length : __lsi;
        const __p1 = __u.substring(__i, __lsi);
        __i = __lsi;
        if (__lsi == __u.length) {
          switch (__m) {
            case "POST": {
              let id = __p1;
              let req = __r;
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
              let description = null;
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
              let coverUrl = null;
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
                const owned = await PlaylistRepo.isOwnedByUser(
                  db,
                  playlistId,
                  userId,
                );
                if (!owned) {
                  return RESPONSE_404();
                }
                const updated = await PlaylistRepo.updatePlaylist(
                  db,
                  playlistId,
                  userId,
                  name,
                  description,
                  coverUrl,
                );
                if (!updated) {
                  return RESPONSE_500();
                }
                return new Response(
                  JSON.stringify({
                    data: {
                      ...updated,
                      item_count: Number(updated.item_count ?? 0),
                    },
                  }),
                  RESPONSE_INIT_200,
                );
              } catch (_e) {
                return RESPONSE_500();
              } finally {
                if (db) {
                  await db.release();
                }
              }
            }
            case "DELETE": {
              let id = __p1;
              let req = __r;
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
                const deleted = await PlaylistRepo.deletePlaylist(
                  db,
                  playlistId,
                  userId,
                );
                if (!deleted) {
                  return RESPONSE_404();
                }
                return new Response(
                  JSON.stringify({
                    message: "Success",
                  }),
                  RESPONSE_INIT_200,
                );
              } catch (_e) {
                return RESPONSE_500();
              } finally {
                if (db) {
                  await db.release();
                }
              }
            }
            default:
              return RESPONSE_405();
          }
        } else if (__u.startsWith("/items", __i)) {
          __i += 6;
          if (__u.length == __i) {
            switch (__m) {
              case "GET": {
                let id = __p1;
                let search = __ou.searchParams;
                let req = __r;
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
                  const owned = await PlaylistRepo.isOwnedByUser(
                    db,
                    playlistId,
                    userId,
                  );
                  if (!owned) {
                    return RESPONSE_404();
                  }
                  const rows = await PlaylistRepo.listItems(db, playlistId);
                  return new Response(
                    JSON.stringify({
                      data: rows,
                    }),
                    RESPONSE_INIT_200,
                  );
                } catch (_e) {
                  return RESPONSE_500();
                } finally {
                  if (db) {
                    await db.release();
                  }
                }
              }
              case "POST": {
                let id = __p1;
                let req = __r;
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
                  const owned = await PlaylistRepo.isOwnedByUser(
                    db,
                    playlistId,
                    userId,
                  );
                  if (!owned) {
                    return RESPONSE_404();
                  }
                  await PlaylistRepo.addItem(db, playlistId, surahId);
                  return new Response(
                    JSON.stringify({
                      message: "Success",
                    }),
                    RESPONSE_INIT_200,
                  );
                } catch (_e) {
                  return RESPONSE_500();
                } finally {
                  if (db) {
                    await db.release();
                  }
                }
              }
              default:
                return RESPONSE_405();
            }
          }
          return RESPONSE_404();
        } else if (__u.startsWith("/items/", __i)) {
          __i += 7;
          {
            let __lsi = __u.indexOf("/", __i);
            __lsi = __lsi == -1 ? __u.length : __lsi;
            const __p3 = __u.substring(__i, __lsi);
            __i = __lsi;
            if (__lsi == __u.length) {
              switch (__m) {
                case "DELETE": {
                  let id = __p1;
                  let surahId = __p3;
                  let req = __r;
                  const token = validateAndGetToken(req);
                  if (!token) {
                    return RESPONSE_401();
                  }
                  const playlistId = parseInt(id);
                  const parsedSurahId = parseInt(surahId);
                  if (
                    Number.isNaN(playlistId) || playlistId <= 0 ||
                    Number.isNaN(parsedSurahId) || parsedSurahId < 0
                  ) {
                    return RESPONSE_400();
                  }
                  let db;
                  try {
                    db = await ndb.clientPool.acquire();
                    const userId = await UserRepo.authByToken(db, token);
                    if (userId == null) {
                      return RESPONSE_401();
                    }
                    const owned = await PlaylistRepo.isOwnedByUser(
                      db,
                      playlistId,
                      userId,
                    );
                    if (!owned) {
                      return RESPONSE_404();
                    }
                    await PlaylistRepo.removeItem(
                      db,
                      playlistId,
                      parsedSurahId,
                    );
                    return new Response(
                      JSON.stringify({
                        message: "Success",
                      }),
                      RESPONSE_INIT_200,
                    );
                  } catch (_e) {
                    return RESPONSE_500();
                  } finally {
                    if (db) {
                      await db.release();
                    }
                  }
                }
                default:
                  return RESPONSE_405();
              }
            } else return RESPONSE_404();
          }
          return RESPONSE_404();
        } else return RESPONSE_404();
      }
      return RESPONSE_404();
    } else if (__u.startsWith("/saved-ayats/")) {
      __i = 13;
      {
        let __lsi = __u.indexOf("/", __i);
        __lsi = __lsi == -1 ? __u.length : __lsi;
        const __p1 = __u.substring(__i, __lsi);
        __i = __lsi;
        if (__lsi == __u.length) return RESPONSE_404();
        else {
          let __lsi = __u.indexOf("/", __i + 1);
          __lsi = __lsi == -1 ? __u.length : __lsi;
          const __p2 = __u.substring(__i + 1, __lsi);
          __i = __lsi;
          if (__lsi == __u.length) {
            switch (__m) {
              case "DELETE": {
                let surahId = __p1;
                let ayatNumber = __p2;
                let req = __r;
                const token = validateAndGetToken(req);
                if (!token) {
                  return RESPONSE_401();
                }
                const parsedSurahId = parseInt(surahId);
                const parsedAyatNumber = parseInt(ayatNumber);
                if (
                  Number.isNaN(parsedSurahId) || parsedSurahId < 0 ||
                  Number.isNaN(parsedAyatNumber) || parsedAyatNumber <= 0
                ) {
                  return RESPONSE_400();
                }
                let db;
                try {
                  db = await ndb.clientPool.acquire();
                  const userId = await UserRepo.authByToken(db, token);
                  if (userId == null) {
                    return RESPONSE_401();
                  }
                  await SavedAyatRepo.remove(
                    db,
                    userId,
                    parsedSurahId,
                    parsedAyatNumber,
                  );
                  return new Response(
                    JSON.stringify({
                      message: "Success",
                    }),
                    RESPONSE_INIT_200,
                  );
                } catch (_e) {
                  return RESPONSE_500();
                } finally {
                  if (db) {
                    await db.release();
                  }
                }
              }
              default:
                return RESPONSE_405();
            }
          } else return RESPONSE_404();
        }
        return RESPONSE_404();
      }
      return RESPONSE_404();
    } else return RESPONSE_404();
  };
}
export { compileRoute };
