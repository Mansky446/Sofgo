import { getCachePath } from "./cache.ts";

const DOA_CACHE_FILE = "doa.json";

type DoaApiResponse = {
    status: string,
    total?: number,
    data: unknown[]
};

class IbadahCache {
    private static provinsiCache: string[] | null = null;
    private static kabkotaCache = new Map<string, string[]>();
    private static shalatCache = new Map<string, Record<string, unknown>>();
    private static doaCache: unknown[] | null = null;

    static async getProvinsi(): Promise<string[]> {
        if (IbadahCache.provinsiCache != null) {
            return IbadahCache.provinsiCache;
        }
        const res = await fetch("https://equran.id/api/v2/shalat/provinsi");
        if (!res.ok) {
            throw new Error("Failed to fetch provinsi from equran.id");
        }
        const json = await res.json() as { code?: number, data?: string[] };
        if (json.code != 200 || !Array.isArray(json.data)) {
            throw new Error("Invalid provinsi response from equran.id");
        }
        IbadahCache.provinsiCache = json.data;
        return json.data;
    }

    static async getKabKota(provinsi: string): Promise<string[]> {
        const cached = IbadahCache.kabkotaCache.get(provinsi);
        if (cached != null) {
            return cached;
        }
        const res = await fetch("https://equran.id/api/v2/shalat/kabkota", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ provinsi })
        });
        if (!res.ok) {
            throw new Error("Failed to fetch kabkota from equran.id");
        }
        const json = await res.json() as { code?: number, data?: string[] };
        if (json.code != 200 || !Array.isArray(json.data)) {
            throw new Error("Invalid kabkota response from equran.id");
        }
        IbadahCache.kabkotaCache.set(provinsi, json.data);
        return json.data;
    }

    static async getJadwalShalat(
        provinsi: string,
        kabkota: string,
        bulan: number,
        tahun: number
    ): Promise<Record<string, unknown>> {
        const key = `${provinsi}|${kabkota}|${bulan}|${tahun}`;
        const cached = IbadahCache.shalatCache.get(key);
        if (cached != null) {
            return cached;
        }
        const res = await fetch("https://equran.id/api/v2/shalat", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ provinsi, kabkota, bulan, tahun })
        });
        if (!res.ok) {
            throw new Error("Failed to fetch jadwal shalat from equran.id");
        }
        const json = await res.json() as { code?: number, data?: Record<string, unknown> };
        if (json.code != 200 || json.data == null) {
            throw new Error("Invalid jadwal shalat response from equran.id");
        }
        IbadahCache.shalatCache.set(key, json.data);
        return json.data;
    }

    static async getDoaList(): Promise<unknown[]> {
        if (IbadahCache.doaCache != null) {
            return IbadahCache.doaCache;
        }

        const doaPath = getCachePath(DOA_CACHE_FILE);
        try {
            const text = await Deno.readTextFile(doaPath);
            if (text.trim().length > 0) {
                const parsed = JSON.parse(text);
                if (Array.isArray(parsed) && parsed.length > 0) {
                    IbadahCache.doaCache = parsed;
                    return parsed;
                }
            }
        } catch (_e) {
            // Cache belum ada, lanjut fetch dari equran.id
        }

        const res = await fetch("https://equran.id/api/doa");
        if (!res.ok) {
            throw new Error("Failed to fetch doa from equran.id");
        }
        const json = await res.json() as DoaApiResponse;
        if (!Array.isArray(json.data)) {
            throw new Error("Invalid doa response from equran.id");
        }

        IbadahCache.doaCache = json.data;
        try {
            await Deno.writeTextFile(doaPath, JSON.stringify(json.data));
        } catch (_e) {
            // Abaikan jika gagal menulis cache disk
        }
        return json.data;
    }
}

export { IbadahCache };
