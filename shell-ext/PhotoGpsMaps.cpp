// Windows 11 modern context menu verb: "Open in Google Maps".
// Delegates the actual work to ..\Open-InMaps.ps1 (relative to this DLL) so the GPS logic lives in one place.
#include <windows.h>
#include <shobjidl_core.h>
#include <shlwapi.h>
#include <new>
#include <string>

// {A5210663-3E19-46B0-BA97-58EC06A0329A} — packaged (Win11 modern menu); must match AppxManifest.xml
static const CLSID CLSID_OpenInMaps = {0xa5210663, 0x3e19, 0x46b0, {0xba, 0x97, 0x58, 0xec, 0x06, 0xa0, 0x32, 0x9a}};
// {CABBB5D5-5B43-4A6F-8AF9-0518175EE34A} — unpackaged HKCU registration (classic menu ExplorerCommandHandler); must match install.ps1
static const CLSID CLSID_OpenInMapsClassic = {0xcabbb5d5, 0x5b43, 0x4a6f, {0x8a, 0xf9, 0x05, 0x18, 0x17, 0x5e, 0xe3, 0x4a}};

static HMODULE g_module;
static LONG g_refs;

static std::wstring RepoPath(const wchar_t* relative) {
    wchar_t buf[MAX_PATH];
    GetModuleFileNameW(g_module, buf, MAX_PATH);
    PathRemoveFileSpecW(buf);  // ...\bin
    PathRemoveFileSpecW(buf);  // repo root
    PathAppendW(buf, relative);
    return buf;
}

class OpenInMapsCommand final : public IExplorerCommand {
    LONG m_ref = 1;
public:
    OpenInMapsCommand() { InterlockedIncrement(&g_refs); }
    ~OpenInMapsCommand() { InterlockedDecrement(&g_refs); }

    IFACEMETHODIMP QueryInterface(REFIID riid, void** ppv) override {
        if (riid == IID_IUnknown || riid == __uuidof(IExplorerCommand)) {
            *ppv = static_cast<IExplorerCommand*>(this);
            AddRef();
            return S_OK;
        }
        *ppv = nullptr;
        return E_NOINTERFACE;
    }
    IFACEMETHODIMP_(ULONG) AddRef() override { return InterlockedIncrement(&m_ref); }
    IFACEMETHODIMP_(ULONG) Release() override {
        LONG r = InterlockedDecrement(&m_ref);
        if (!r) delete this;
        return r;
    }

    IFACEMETHODIMP GetTitle(IShellItemArray*, LPWSTR* name) override { return SHStrDupW(L"Open in Google Maps", name); }
    IFACEMETHODIMP GetIcon(IShellItemArray*, LPWSTR* icon) override { return SHStrDupW(RepoPath(L"assets\\icon.ico").c_str(), icon); }
    IFACEMETHODIMP GetToolTip(IShellItemArray*, LPWSTR* tip) override { *tip = nullptr; return E_NOTIMPL; }
    IFACEMETHODIMP GetCanonicalName(GUID* guid) override { *guid = CLSID_OpenInMaps; return S_OK; }
    IFACEMETHODIMP GetFlags(EXPCMDFLAGS* flags) override { *flags = ECF_DEFAULT; return S_OK; }
    IFACEMETHODIMP EnumSubCommands(IEnumExplorerCommand** e) override { *e = nullptr; return E_NOTIMPL; }

    IFACEMETHODIMP GetState(IShellItemArray* items, BOOL, EXPCMDSTATE* state) override {
        DWORD count = 0;
        if (items) items->GetCount(&count);
        *state = count > 0 ? ECS_ENABLED : ECS_HIDDEN;
        return S_OK;
    }

    // All selected paths go to a UTF-16 list file (avoids the 32K command-line limit); the script deletes it.
    IFACEMETHODIMP Invoke(IShellItemArray* items, IBindCtx*) override {
        if (!items) return E_INVALIDARG;
        DWORD count = 0;
        items->GetCount(&count);
        std::wstring list = L"\xFEFF";
        for (DWORD i = 0; i < count; ++i) {
            IShellItem* item = nullptr;
            if (FAILED(items->GetItemAt(i, &item))) continue;
            PWSTR path = nullptr;
            if (SUCCEEDED(item->GetDisplayName(SIGDN_FILESYSPATH, &path))) {
                list += path;
                list += L"\r\n";
                CoTaskMemFree(path);
            }
            item->Release();
        }

        wchar_t tmpDir[MAX_PATH], listPath[MAX_PATH];
        GetTempPathW(MAX_PATH, tmpDir);
        if (!GetTempFileNameW(tmpDir, L"pgm", 0, listPath)) return HRESULT_FROM_WIN32(GetLastError());
        HANDLE f = CreateFileW(listPath, GENERIC_WRITE, 0, nullptr, CREATE_ALWAYS, FILE_ATTRIBUTE_TEMPORARY, nullptr);
        if (f == INVALID_HANDLE_VALUE) return HRESULT_FROM_WIN32(GetLastError());
        DWORD written = 0;
        BOOL ok = WriteFile(f, list.data(), static_cast<DWORD>(list.size() * sizeof(wchar_t)), &written, nullptr);
        CloseHandle(f);
        if (!ok) return HRESULT_FROM_WIN32(GetLastError());

        // Absolute powershell path (no search-path / current-dir planting). Paths never reach the command line:
        // only our script path and the temp list path (neither can contain '"' on Windows).
        wchar_t sysDir[MAX_PATH];
        GetSystemDirectoryW(sysDir, MAX_PATH);
        std::wstring exe = std::wstring(sysDir) + L"\\WindowsPowerShell\\v1.0\\powershell.exe";
        std::wstring cmd = L"\"" + exe + L"\" -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File \"" +
                           RepoPath(L"Open-InMaps.ps1") + L"\" -ListFile \"" + listPath + L"\"";

        STARTUPINFOW si{sizeof(si)};
        si.dwFlags = STARTF_USESHOWWINDOW;
        si.wShowWindow = SW_HIDE;
        PROCESS_INFORMATION pi{};
        if (!CreateProcessW(exe.c_str(), cmd.data(), nullptr, nullptr, FALSE, CREATE_NO_WINDOW, nullptr, nullptr, &si, &pi))
            return HRESULT_FROM_WIN32(GetLastError());
        CloseHandle(pi.hThread);
        CloseHandle(pi.hProcess);
        return S_OK;
    }
};

class Factory final : public IClassFactory {
public:
    IFACEMETHODIMP QueryInterface(REFIID riid, void** ppv) override {
        if (riid == IID_IUnknown || riid == IID_IClassFactory) {
            *ppv = static_cast<IClassFactory*>(this);
            return S_OK;
        }
        *ppv = nullptr;
        return E_NOINTERFACE;
    }
    IFACEMETHODIMP_(ULONG) AddRef() override { return 2; }   // static instance
    IFACEMETHODIMP_(ULONG) Release() override { return 1; }
    IFACEMETHODIMP CreateInstance(IUnknown* outer, REFIID riid, void** ppv) override {
        *ppv = nullptr;
        if (outer) return CLASS_E_NOAGGREGATION;
        auto* cmd = new (std::nothrow) OpenInMapsCommand();
        if (!cmd) return E_OUTOFMEMORY;
        HRESULT hr = cmd->QueryInterface(riid, ppv);
        cmd->Release();
        return hr;
    }
    IFACEMETHODIMP LockServer(BOOL lock) override {
        lock ? InterlockedIncrement(&g_refs) : InterlockedDecrement(&g_refs);
        return S_OK;
    }
};
static Factory g_factory;

BOOL APIENTRY DllMain(HMODULE module, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) {
        g_module = module;
        DisableThreadLibraryCalls(module);
    }
    return TRUE;
}

STDAPI DllGetClassObject(REFCLSID clsid, REFIID riid, void** ppv) {
    if (clsid != CLSID_OpenInMaps && clsid != CLSID_OpenInMapsClassic) {
        *ppv = nullptr;
        return CLASS_E_CLASSNOTAVAILABLE;
    }
    return g_factory.QueryInterface(riid, ppv);
}

STDAPI DllCanUnloadNow() { return g_refs == 0 ? S_OK : S_FALSE; }
