/* SPDX-License-Identifier: LGPL-2.1-or-later
 * Is there a graphics card (not a software renderer) with Vulkan 1.3, which DXVK needs? Exit status: 0 yes, 1 no.
 * Prints what it found. Build: cc -O2 -o vkcheck vkcheck.c -ldl */
#include <dlfcn.h>
#include <stdio.h>
#define VK_NO_PROTOTYPES
#include <vulkan/vulkan.h>

int main(void)
{
    static const char *types[] = { "other", "integrated", "discrete", "virtual", "software" };
    VkApplicationInfo app = { VK_STRUCTURE_TYPE_APPLICATION_INFO, .apiVersion = VK_API_VERSION_1_3 };
    VkInstanceCreateInfo info = { VK_STRUCTURE_TYPE_INSTANCE_CREATE_INFO, .pApplicationInfo = &app };
    PFN_vkGetInstanceProcAddr get;
    PFN_vkCreateInstance create;
    VkPhysicalDevice devices[16];
    unsigned int i, count = 16;
    VkInstance instance;
    int found = 0;
    void *lib;

    if (!(lib = dlopen( "libvulkan.so.1", RTLD_NOW )) ||
        !(get = (PFN_vkGetInstanceProcAddr)dlsym( lib, "vkGetInstanceProcAddr" )) ||
        !(create = (PFN_vkCreateInstance)get( NULL, "vkCreateInstance" )) || create( &info, NULL, &instance ))
    {
        puts( "no Vulkan" );
        return 1;
    }
    if (((PFN_vkEnumeratePhysicalDevices)get( instance, "vkEnumeratePhysicalDevices" ))( instance, &count, devices ) < 0) count = 0;
    for (i = 0; i < count; i++)
    {
        VkPhysicalDeviceProperties p;

        ((PFN_vkGetPhysicalDeviceProperties)get( instance, "vkGetPhysicalDeviceProperties" ))( devices[i], &p );
        printf( "%s: Vulkan %u.%u, %s\n", p.deviceName, VK_API_VERSION_MAJOR(p.apiVersion), VK_API_VERSION_MINOR(p.apiVersion),
                p.deviceType <= VK_PHYSICAL_DEVICE_TYPE_CPU ? types[p.deviceType] : "unknown" );
        if (p.apiVersion >= VK_API_VERSION_1_3 && p.deviceType != VK_PHYSICAL_DEVICE_TYPE_CPU) found = 1;
    }
    if (!count) puts( "no Vulkan graphics card" );
    return !found;
}
