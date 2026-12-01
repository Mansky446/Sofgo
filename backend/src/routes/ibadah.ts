import { IbadahCache } from "../models/ibadah_cache.ts";
import {
    parseRequestBody,
    RESPONSE_400,
    RESPONSE_500,
    RESPONSE_INIT_200,
    router
} from "./holder.ts";

router.get("/ibadah/shalat/provinsi", async (): Promise<Response> => {
    try {
        const data = await IbadahCache.getProvinsi();
        return new Response(JSON.stringify({ data }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    }
});

router.post("/ibadah/shalat/kabkota", async (req: Request): Promise<Response> => {
    const body = await parseRequestBody(req);
    if (body == null) {
        return RESPONSE_400();
    }
    const rawProvinsi = body["provinsi"];
    if (rawProvinsi == null || typeof rawProvinsi != "string" || rawProvinsi.trim().length == 0) {
        return RESPONSE_400();
    }

    try {
        const data = await IbadahCache.getKabKota(rawProvinsi.trim());
        return new Response(JSON.stringify({ data }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    }
});

router.post("/ibadah/shalat/jadwal", async (req: Request): Promise<Response> => {
    const body = await parseRequestBody(req);
    if (body == null) {
        return RESPONSE_400();
    }

    const rawProvinsi = body["provinsi"];
    const rawKabKota = body["kabkota"];
    if (
        rawProvinsi == null || typeof rawProvinsi != "string" || rawProvinsi.trim().length == 0 ||
        rawKabKota == null || typeof rawKabKota != "string" || rawKabKota.trim().length == 0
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
        : (now.getMonth() + 1);
    const tahun = typeof rawTahun == "number"
        ? rawTahun
        : typeof rawTahun == "string"
        ? parseInt(rawTahun)
        : now.getFullYear();

    if (Number.isNaN(bulan) || bulan < 1 || bulan > 12 || Number.isNaN(tahun) || tahun < 2000) {
        return RESPONSE_400();
    }

    try {
        const data = await IbadahCache.getJadwalShalat(
            rawProvinsi.trim(),
            rawKabKota.trim(),
            bulan,
            tahun
        );
        return new Response(JSON.stringify({ data }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    }
});

router.get("/ibadah/doa", async (): Promise<Response> => {
    try {
        const data = await IbadahCache.getDoaList();
        return new Response(JSON.stringify({ total: data.length, data }), RESPONSE_INIT_200);
    } catch (_e) {
        return RESPONSE_500();
    }
});
