// Lê controles com fio que falam o protocolo do Xbox 360. O macOS não os expõe
// como controle, então a Godot não os vê; aqui o USB é lido direto, sem driver.
// Só entrega os bytes: quem os entende é game/usb_pad.gd.
// ponytail: um controle por vez, porque cada computador tem um jogador.
#include <CoreFoundation/CoreFoundation.h>
#include <IOKit/IOCFPlugIn.h>
#include <IOKit/IOKitLib.h>
#include <IOKit/usb/IOUSBLib.h>
#include <pthread.h>
#include <stdatomic.h>
#include <string.h>
#include <unistd.h>

#include "gdextension_interface.h"

enum { REPORT = 20, PACKET = 64 };

typedef IOUSBInterfaceInterface300 **Pad;

static pthread_t worker;
static bool started = false; // Só a thread principal mexe.
static atomic_bool running = false;
static pthread_mutex_t lock = PTHREAD_MUTEX_INITIALIZER;
static UInt8 latest[REPORT];
static bool has_report = false;

// Só a thread de leitura mexe.
static UInt8 packet[PACKET];
static UInt8 pipe_in = 0;
static UInt16 pipe_size = 0; // Pedir mais que um pacote prenderia o relatório até chegar o próximo.
static bool lost = false;

static void keep(const UInt8 *report) {
	pthread_mutex_lock(&lock);
	has_report = report != NULL;
	if (report) {
		memcpy(latest, report, REPORT);
	}
	pthread_mutex_unlock(&lock);
}

static void on_read(void *context, IOReturn result, void *size) {
	Pad pad = context;
	if (result != kIOReturnSuccess) {
		lost = true;
		return;
	}
	// Tipo 0 com 20 bytes é o estado dos botões; o resto é aviso de luz e afins.
	if ((uintptr_t)size >= REPORT && packet[0] == 0 && packet[1] == REPORT) {
		keep(packet);
	}
	lost = (*pad)->ReadPipeAsync(pad, pipe_in, packet, pipe_size, on_read, pad) != kIOReturnSuccess;
}

static void on_light(void *context, IOReturn result, void *size) {}

static int number(io_service_t service, CFStringRef key) {
	int value = -1;
	CFTypeRef found = IORegistryEntryCreateCFProperty(service, key, kCFAllocatorDefault, 0);
	if (found) {
		if (CFGetTypeID(found) == CFNumberGetTypeID()) {
			CFNumberGetValue(found, kCFNumberIntType, &value);
		}
		CFRelease(found);
	}
	return value;
}

static void close_pad(Pad pad) {
	CFRunLoopSourceRef source = (*pad)->GetInterfaceAsyncEventSource(pad);
	if (source) {
		CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, kCFRunLoopDefaultMode);
	}
	(*pad)->USBInterfaceClose(pad);
	(*pad)->Release(pad);
	keep(NULL);
}

static bool listen(Pad pad) {
	UInt8 count = 0;
	UInt8 pipe_out = 0;
	pipe_in = 0;
	(*pad)->GetNumEndpoints(pad, &count);
	for (UInt8 index = 1; index <= count; index++) {
		UInt8 direction, address, type, interval;
		UInt16 size;
		if ((*pad)->GetPipeProperties(pad, index, &direction, &address, &type, &size, &interval) !=
						kIOReturnSuccess ||
				type != kUSBInterrupt) {
			continue;
		}
		if (direction == kUSBIn && !pipe_in && size >= REPORT && size <= PACKET) {
			pipe_in = index;
			pipe_size = size;
		} else if (direction == kUSBOut) {
			pipe_out = index;
		}
	}
	CFRunLoopSourceRef source = NULL;
	if (!pipe_in || (*pad)->CreateInterfaceAsyncEventSource(pad, &source) != kIOReturnSuccess) {
		return false;
	}
	CFRunLoopAddSource(CFRunLoopGetCurrent(), source, kCFRunLoopDefaultMode);
	CFRelease(source); // A interface e o laço guardam as próprias referências.
	if (pipe_out) {
		// Luz do jogador 1 fixa; sem isso alguns controles ficam piscando.
		static UInt8 light[3] = {1, 3, 6};
		(*pad)->WritePipeAsync(pad, pipe_out, light, sizeof light, on_light, NULL);
	}
	lost = false;
	return (*pad)->ReadPipeAsync(pad, pipe_in, packet, pipe_size, on_read, pad) == kIOReturnSuccess;
}

// Não toma o controle de ninguém: se o sistema ou outro programa já o abriu, a
// abertura falha e a busca tenta de novo depois.
static Pad open_pad(io_service_t service) {
	IOCFPlugInInterface **plugin = NULL;
	SInt32 score = 0;
	if (IOCreatePlugInInterfaceForService(service, kIOUSBInterfaceUserClientTypeID,
				kIOCFPlugInInterfaceID, &plugin, &score) != kIOReturnSuccess ||
			!plugin) {
		return NULL;
	}
	Pad pad = NULL;
	(*plugin)->QueryInterface(
			plugin, CFUUIDGetUUIDBytes(kIOUSBInterfaceInterfaceID300), (LPVOID *)&pad);
	IODestroyPlugInInterface(plugin);
	if (!pad) {
		return NULL;
	}
	if ((*pad)->USBInterfaceOpen(pad) != kIOReturnSuccess) {
		(*pad)->Release(pad);
		return NULL;
	}
	if (!listen(pad)) {
		close_pad(pad);
		return NULL;
	}
	return pad;
}

static Pad find_pad(void) {
	io_iterator_t all = 0;
	Pad pad = NULL;
	if (IOServiceGetMatchingServices(
				MACH_PORT_NULL, IOServiceMatching("IOUSBHostInterface"), &all) != kIOReturnSuccess) {
		return NULL;
	}
	io_service_t service;
	while ((service = IOIteratorNext(all))) {
		if (!pad && number(service, CFSTR("bInterfaceClass")) == 255 &&
				number(service, CFSTR("bInterfaceSubClass")) == 93 &&
				number(service, CFSTR("bInterfaceProtocol")) == 1) {
			pad = open_pad(service);
		}
		IOObjectRelease(service);
	}
	IOObjectRelease(all);
	return pad;
}

static void *work(void *unused) {
	Pad pad = NULL;
	for (int turn = 0; running; turn++) {
		if (pad) {
			CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.1, false);
			if (lost) {
				close_pad(pad);
				pad = NULL;
			}
			continue;
		}
		if (turn % 10 == 0) {
			pad = find_pad();
		}
		if (!pad) {
			usleep(100000);
		}
	}
	if (pad) {
		close_pad(pad);
	}
	return NULL;
}

static void start(void) {
	if (!started) {
		running = true;
		started = pthread_create(&worker, NULL, work, NULL) == 0;
	}
}

static void stop(void) {
	if (started) {
		running = false;
		pthread_join(worker, NULL);
		started = false;
	}
}

// Daqui para baixo, só a ligação com a Godot.

typedef struct {
	_Alignas(8) UInt8 bytes[16];
} Name; // StringName e PackedByteArray cabem com folga.

static GDExtensionInterfaceGetProcAddress api;
static GDExtensionClassLibraryPtr library;
static GDExtensionInterfaceClassdbConstructObject2 construct;
static GDExtensionInterfaceObjectSetInstance set_instance;
static GDExtensionInterfaceObjectMethodBindPtrcall call_bound;
static GDExtensionMethodBindPtr notification;
static GDExtensionInterfacePackedByteArrayOperatorIndex byte_at;
static GDExtensionPtrConstructor new_bytes;
static GDExtensionPtrDestructor free_bytes;
static GDExtensionPtrBuiltInMethod resize_bytes;
static GDExtensionVariantFromTypeConstructorFunc bytes_to_variant;
static Name class_name, parent_name, empty_name, empty_text;

static GDExtensionObjectPtr create(void *data, GDExtensionBool notify) {
	GDExtensionObjectPtr object = construct(&parent_name);
	set_instance(object, &class_name, &library);
	if (notify) {
		int64_t what = 0; // NOTIFICATION_POSTINITIALIZE
		GDExtensionBool reversed = false;
		GDExtensionConstTypePtr args[2] = {&what, &reversed};
		call_bound(notification, object, args, NULL);
	}
	return object;
}

static void destroy(void *data, GDExtensionClassInstancePtr instance) {
	stop();
}

static void start_ptr(void *data, GDExtensionClassInstancePtr self,
		const GDExtensionConstTypePtr *args, GDExtensionTypePtr out) {
	start();
}

static void start_call(void *data, GDExtensionClassInstancePtr self,
		const GDExtensionConstVariantPtr *args, GDExtensionInt count, GDExtensionVariantPtr out,
		GDExtensionCallError *error) {
	start();
}

static void stop_ptr(void *data, GDExtensionClassInstancePtr self,
		const GDExtensionConstTypePtr *args, GDExtensionTypePtr out) {
	stop();
}

static void stop_call(void *data, GDExtensionClassInstancePtr self,
		const GDExtensionConstVariantPtr *args, GDExtensionInt count, GDExtensionVariantPtr out,
		GDExtensionCallError *error) {
	stop();
}

// `out` já é um PackedByteArray válido, mas pode trazer o conteúdo da leitura anterior.
static void poll_ptr(void *data, GDExtensionClassInstancePtr self,
		const GDExtensionConstTypePtr *args, GDExtensionTypePtr out) {
	UInt8 copy[REPORT];
	pthread_mutex_lock(&lock);
	bool found = has_report;
	memcpy(copy, latest, REPORT);
	pthread_mutex_unlock(&lock);
	int64_t size = found ? REPORT : 0;
	int64_t failed = 0;
	GDExtensionConstTypePtr resize_args[1] = {&size};
	resize_bytes(out, resize_args, &failed, 1);
	if (found && !failed) {
		memcpy(byte_at(out, 0), copy, REPORT);
	}
}

static void poll_call(void *data, GDExtensionClassInstancePtr self,
		const GDExtensionConstVariantPtr *args, GDExtensionInt count, GDExtensionVariantPtr out,
		GDExtensionCallError *error) {
	Name bytes;
	new_bytes(&bytes, NULL);
	poll_ptr(data, self, NULL, &bytes);
	bytes_to_variant(out, &bytes);
	free_bytes(&bytes);
}

static void add_method(const char *name, GDExtensionClassMethodCall call,
		GDExtensionClassMethodPtrCall ptrcall, bool returns_bytes) {
	Name method;
	((GDExtensionInterfaceStringNameNewWithLatin1Chars)api("string_name_new_with_latin1_chars"))(
			&method, name, false);
	GDExtensionPropertyInfo result = {
		.type = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY,
		.name = &empty_name,
		.class_name = &empty_name,
		.hint_string = &empty_text,
		.usage = 6,
	};
	GDExtensionClassMethodInfo info = {
		.name = &method,
		.call_func = call,
		.ptrcall_func = ptrcall,
		.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT,
		.has_return_value = returns_bytes,
		.return_value_info = returns_bytes ? &result : NULL,
	};
	((GDExtensionInterfaceClassdbRegisterExtensionClassMethod)api(
			"classdb_register_extension_class_method"))(library, &class_name, &info);
}

static void initialize(void *data, GDExtensionInitializationLevel level) {
	if (level != GDEXTENSION_INITIALIZATION_SCENE) {
		return;
	}
	GDExtensionInterfaceStringNameNewWithLatin1Chars name =
			(GDExtensionInterfaceStringNameNewWithLatin1Chars)api("string_name_new_with_latin1_chars");
	name(&class_name, "XpadReader", false);
	name(&parent_name, "Object", false);
	name(&empty_name, "", false);
	((GDExtensionInterfaceStringNewWithLatin1Chars)api("string_new_with_latin1_chars"))(
			&empty_text, "");
	construct = (GDExtensionInterfaceClassdbConstructObject2)api("classdb_construct_object2");
	set_instance = (GDExtensionInterfaceObjectSetInstance)api("object_set_instance");
	call_bound = (GDExtensionInterfaceObjectMethodBindPtrcall)api("object_method_bind_ptrcall");
	Name notify;
	name(&notify, "notification", false);
	notification = ((GDExtensionInterfaceClassdbGetMethodBind)api("classdb_get_method_bind"))(
			&parent_name, &notify, 4023243586);
	byte_at = (GDExtensionInterfacePackedByteArrayOperatorIndex)api(
			"packed_byte_array_operator_index");
	GDExtensionVariantType type = GDEXTENSION_VARIANT_TYPE_PACKED_BYTE_ARRAY;
	new_bytes = ((GDExtensionInterfaceVariantGetPtrConstructor)api("variant_get_ptr_constructor"))(
			type, 0);
	free_bytes = ((GDExtensionInterfaceVariantGetPtrDestructor)api("variant_get_ptr_destructor"))(type);
	bytes_to_variant = ((GDExtensionInterfaceGetVariantFromTypeConstructor)api(
			"get_variant_from_type_constructor"))(type);
	Name resize;
	name(&resize, "resize", false);
	resize_bytes = ((GDExtensionInterfaceVariantGetPtrBuiltinMethod)api(
			"variant_get_ptr_builtin_method"))(type, &resize, 848867239);
	GDExtensionClassCreationInfo4 info = {
		.is_exposed = true,
		.create_instance_func = create,
		.free_instance_func = destroy,
	};
	((GDExtensionInterfaceClassdbRegisterExtensionClass4)api(
			"classdb_register_extension_class4"))(library, &class_name, &parent_name, &info);
	add_method("start", start_call, start_ptr, false);
	add_method("stop", stop_call, stop_ptr, false);
	add_method("poll", poll_call, poll_ptr, true);
}

static void deinitialize(void *data, GDExtensionInitializationLevel level) {
	if (level == GDEXTENSION_INITIALIZATION_SCENE) {
		stop();
		((GDExtensionInterfaceClassdbUnregisterExtensionClass)api(
				"classdb_unregister_extension_class"))(library, &class_name);
	}
}

__attribute__((visibility("default"))) GDExtensionBool xpad_init(
		GDExtensionInterfaceGetProcAddress get_proc_address, GDExtensionClassLibraryPtr from,
		GDExtensionInitialization *out) {
	api = get_proc_address;
	library = from;
	out->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	out->initialize = initialize;
	out->deinitialize = deinitialize;
	return true;
}
